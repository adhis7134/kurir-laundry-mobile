<?php

declare(strict_types=1);

date_default_timezone_set('Asia/Jakarta');

const DB_HOST = '127.0.0.1';
const DB_PORT = 3306;
const DB_NAME = 'db_kurir_laundry';
const DB_USER = 'root';
const DB_PASS = '';

const VALID_STATUS = ['Dikirim ke Laundry', 'Siap Diambil', 'Selesai Diambil'];
const VALID_BAYAR = ['Belum Lunas', 'Lunas'];
const VALID_KATEGORI_FOTO = ['Kotor', 'Bersih_Struk'];

/**
 * Mengembalikan koneksi PDO singleton ke MySQL XAMPP.
 */
function get_pdo(): PDO
{
    static $pdo = null;
    if ($pdo instanceof PDO) {
        return $pdo;
    }

    $host = getenv('LAUNDRY_DB_HOST') ?: DB_HOST;
    $port = getenv('LAUNDRY_DB_PORT') ?: (string) DB_PORT;
    $name = getenv('LAUNDRY_DB_NAME') ?: DB_NAME;
    $user = getenv('LAUNDRY_DB_USER') ?: DB_USER;
    $pass = getenv('LAUNDRY_DB_PASS');
    if ($pass === false) {
        $pass = DB_PASS;
    }

    $dsn = sprintf('mysql:host=%s;port=%s;dbname=%s;charset=utf8mb4', $host, $port, $name);
    $pdo = new PDO($dsn, $user, $pass, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);

    return $pdo;
}

/**
 * Mengirim respons JSON terstandar lalu menghentikan eksekusi.
 */
function json_response(array $payload, int $statusCode = 200): void
{
    http_response_code($statusCode);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

/**
 * Membaca payload dari JSON body atau form-data $_POST.
 */
function read_request_data(): array
{
    $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
    if (stripos($contentType, 'application/json') !== false) {
        $raw = file_get_contents('php://input');
        if ($raw !== false && trim($raw) !== '') {
            $decoded = json_decode($raw, true);
            if (is_array($decoded)) {
                return $decoded;
            }
        }
        return [];
    }

    return $_POST;
}

/**
 * Memastikan direktori upload foto cucian tersedia.
 */
function ensure_upload_dir(): string
{
    $dir = __DIR__ . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'cucian';
    if (!is_dir($dir)) {
        mkdir($dir, 0775, true);
    }
    return $dir;
}

/**
 * Membuat URL publik untuk file foto cucian berdasarkan host request.
 */
function build_photo_url(string $fileName): string
{
    $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
    $host = $_SERVER['HTTP_HOST'] ?? 'localhost';
    $scriptDir = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '/kurir-laundry-api/index.php')), '/');
    return sprintf('%s://%s%s/uploads/cucian/%s', $scheme, $host, $scriptDir, rawurlencode($fileName));
}

/**
 * Mengubah array $_FILES['foto'] menjadi list file terstruktur.
 */
function normalize_uploaded_files(string $fieldName = 'foto'): array
{
    if (empty($_FILES[$fieldName])) {
        return [];
    }

    $entry = $_FILES[$fieldName];
    if (!is_array($entry['name'])) {
        return [$entry];
    }

    $normalized = [];
    $count = count($entry['name']);
    for ($i = 0; $i < $count; $i++) {
        $normalized[] = [
            'name' => $entry['name'][$i] ?? '',
            'type' => $entry['type'][$i] ?? '',
            'tmp_name' => $entry['tmp_name'][$i] ?? '',
            'error' => $entry['error'][$i] ?? UPLOAD_ERR_NO_FILE,
            'size' => $entry['size'][$i] ?? 0,
        ];
    }
    return $normalized;
}

/**
 * Mencari atau membuat data master pelanggan di tb_pelanggan (normalisasi 3NF).
 */
function resolve_or_create_pelanggan(PDO $pdo, array $data): int
{
    $idPelanggan = isset($data['id_pelanggan']) && $data['id_pelanggan'] !== ''
        ? (int) $data['id_pelanggan']
        : 0;
    $nama = trim((string) ($data['nama_pelanggan'] ?? ''));
    $noHp = trim((string) ($data['no_hp_pelanggan'] ?? ($data['no_hp'] ?? '')));
    $alamat = trim((string) ($data['alamat_jemput'] ?? ($data['alamat'] ?? '')));

    if ($idPelanggan > 0) {
        $check = $pdo->prepare('SELECT id_pelanggan, no_hp, alamat FROM tb_pelanggan WHERE id_pelanggan = :id LIMIT 1');
        $check->execute([':id' => $idPelanggan]);
        $existing = $check->fetch();
        if (!$existing) {
            throw new InvalidArgumentException('Pelanggan tidak ditemukan.');
        }

        if ($noHp !== '' || $alamat !== '') {
            $upd = $pdo->prepare(
                'UPDATE tb_pelanggan
                 SET no_hp = COALESCE(NULLIF(:no_hp, ""), no_hp),
                     alamat = COALESCE(NULLIF(:alamat, ""), alamat)
                 WHERE id_pelanggan = :id'
            );
            $upd->execute([
                ':no_hp' => $noHp,
                ':alamat' => $alamat,
                ':id' => $idPelanggan,
            ]);
        }
        return $idPelanggan;
    }

    if ($nama === '') {
        throw new InvalidArgumentException('Nama pelanggan wajib diisi.');
    }

    $find = $pdo->prepare(
        'SELECT id_pelanggan, no_hp, alamat
         FROM tb_pelanggan
         WHERE LOWER(nama_pelanggan) = LOWER(:nama)
         LIMIT 1'
    );
    $find->execute([':nama' => $nama]);
    $existing = $find->fetch();

    if ($existing) {
        $foundId = (int) $existing['id_pelanggan'];
        if ($noHp !== '' || $alamat !== '') {
            $upd = $pdo->prepare(
                'UPDATE tb_pelanggan
                 SET no_hp = COALESCE(NULLIF(:no_hp, ""), no_hp),
                     alamat = COALESCE(NULLIF(:alamat, ""), alamat)
                 WHERE id_pelanggan = :id'
            );
            $upd->execute([
                ':no_hp' => $noHp,
                ':alamat' => $alamat,
                ':id' => $foundId,
            ]);
        }
        return $foundId;
    }

    $tempCode = 'PLG-TMP-' . bin2hex(random_bytes(4));
    $insert = $pdo->prepare(
        'INSERT INTO tb_pelanggan (kode_pelanggan, nama_pelanggan, no_hp, alamat)
         VALUES (:kode, :nama, :no_hp, :alamat)'
    );
    $insert->execute([
        ':kode' => $tempCode,
        ':nama' => $nama,
        ':no_hp' => $noHp !== '' ? $noHp : null,
        ':alamat' => $alamat !== '' ? $alamat : null,
    ]);
    $newId = (int) $pdo->lastInsertId();

    $kodePelanggan = sprintf('PLG-%04d', $newId);
    $updCode = $pdo->prepare('UPDATE tb_pelanggan SET kode_pelanggan = :kode WHERE id_pelanggan = :id');
    $updCode->execute([':kode' => $kodePelanggan, ':id' => $newId]);

    return $newId;
}

/**
 * Mencatat audit log perubahan status transaksi ke tb_riwayat_status.
 */
function record_status_history(
    PDO $pdo,
    int $transaksiId,
    ?string $prevStatus,
    string $newStatus,
    ?string $keterangan = null
): void {
    $stmt = $pdo->prepare(
        'INSERT INTO tb_riwayat_status (id_transaksi, status_sebelumnya, status_baru, keterangan, waktu_ubah)
         VALUES (:id_transaksi, :prev_status, :new_status, :keterangan, NOW())'
    );
    $stmt->execute([
        ':id_transaksi' => $transaksiId,
        ':prev_status' => $prevStatus,
        ':new_status' => $newStatus,
        ':keterangan' => ($keterangan !== null && trim($keterangan) !== '') ? trim($keterangan) : null,
    ]);
}

/**
 * Memvalidasi dan menyimpan foto upload (multipart atau base64) ke disk dan database.
 */
function save_transaction_photos(
    PDO $pdo,
    int $transaksiId,
    string $kategori,
    array $uploadedFiles,
    array $base64List = []
): array {
    if (!in_array($kategori, VALID_KATEGORI_FOTO, true)) {
        throw new InvalidArgumentException('Kategori foto tidak valid.');
    }

    $uploadDir = ensure_upload_dir();
    $saved = [];
    $allowedMimes = [
        'image/jpeg' => 'jpg',
        'image/jpg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
    ];
    $finfo = new finfo(FILEINFO_MIME_TYPE);

    $insertStmt = $pdo->prepare(
        'INSERT INTO tb_foto_cucian (id_transaksi, nama_file_foto, kategori_foto, waktu_foto)
         VALUES (:id_transaksi, :nama_file_foto, :kategori_foto, NOW())'
    );

    foreach ($uploadedFiles as $file) {
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
            continue;
        }
        if (($file['error'] ?? UPLOAD_ERR_OK) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('Gagal mengunggah salah satu file foto.');
        }

        $tmpName = (string) ($file['tmp_name'] ?? '');
        if ($tmpName === '' || !is_uploaded_file($tmpName)) {
            throw new RuntimeException('File upload tidak valid.');
        }

        $mime = $finfo->file($tmpName) ?: '';
        if (!isset($allowedMimes[$mime])) {
            throw new InvalidArgumentException('Format foto harus JPG, PNG, atau WEBP.');
        }

        $ext = $allowedMimes[$mime];
        $fileName = sprintf('cucian_%d_%s_%s.%s', $transaksiId, strtolower($kategori), bin2hex(random_bytes(5)), $ext);
        $targetPath = $uploadDir . DIRECTORY_SEPARATOR . $fileName;

        if (!move_uploaded_file($tmpName, $targetPath)) {
            throw new RuntimeException('Gagal memindahkan file foto ke folder upload.');
        }

        $insertStmt->execute([
            ':id_transaksi' => $transaksiId,
            ':nama_file_foto' => $fileName,
            ':kategori_foto' => $kategori,
        ]);

        $saved[] = [
            'id_foto' => (int) $pdo->lastInsertId(),
            'id_transaksi' => $transaksiId,
            'nama_file_foto' => $fileName,
            'kategori_foto' => $kategori,
            'url' => build_photo_url($fileName),
        ];
    }

    foreach ($base64List as $item) {
        if (!is_string($item) || trim($item) === '') {
            continue;
        }
        $rawBase64 = $item;
        if (str_contains($item, ';base64,')) {
            $parts = explode(';base64,', $item, 2);
            $rawBase64 = $parts[1];
        }
        $binary = base64_decode($rawBase64, true);
        if ($binary === false || $binary === '') {
            continue;
        }

        $mime = $finfo->buffer($binary) ?: '';
        if (!isset($allowedMimes[$mime])) {
            continue;
        }

        $ext = $allowedMimes[$mime];
        $fileName = sprintf('cucian_%d_%s_%s.%s', $transaksiId, strtolower($kategori), bin2hex(random_bytes(5)), $ext);
        $targetPath = $uploadDir . DIRECTORY_SEPARATOR . $fileName;
        if (file_put_contents($targetPath, $binary) === false) {
            throw new RuntimeException('Gagal menyimpan foto base64.');
        }

        $insertStmt->execute([
            ':id_transaksi' => $transaksiId,
            ':nama_file_foto' => $fileName,
            ':kategori_foto' => $kategori,
        ]);

        $saved[] = [
            'id_foto' => (int) $pdo->lastInsertId(),
            'id_transaksi' => $transaksiId,
            'nama_file_foto' => $fileName,
            'kategori_foto' => $kategori,
            'url' => build_photo_url($fileName),
        ];
    }

    return $saved;
}

/**
 * Menggabungkan list transaksi dengan foto cucian dan riwayat status dalam batch query.
 */
function attach_photos_to_transactions(PDO $pdo, array $rows): array
{
    if (empty($rows)) {
        return [];
    }

    $ids = array_map(static fn(array $r): int => (int) $r['id_transaksi'], $rows);
    $placeholders = implode(',', array_fill(0, count($ids), '?'));

    $photoStmt = $pdo->prepare(
        "SELECT id_foto, id_transaksi, nama_file_foto, kategori_foto, waktu_foto
         FROM tb_foto_cucian
         WHERE id_transaksi IN ($placeholders)
         ORDER BY waktu_foto ASC, id_foto ASC"
    );
    $photoStmt->execute($ids);
    $photos = $photoStmt->fetchAll();

    $groupedPhotos = [];
    foreach ($photos as $photo) {
        $tid = (int) $photo['id_transaksi'];
        $entry = [
            'id_foto' => (int) $photo['id_foto'],
            'id_transaksi' => $tid,
            'nama_file_foto' => $photo['nama_file_foto'],
            'kategori_foto' => $photo['kategori_foto'],
            'waktu_foto' => $photo['waktu_foto'],
            'url' => build_photo_url($photo['nama_file_foto']),
        ];
        if (!isset($groupedPhotos[$tid])) {
            $groupedPhotos[$tid] = ['Kotor' => [], 'Bersih_Struk' => []];
        }
        $groupedPhotos[$tid][$photo['kategori_foto']][] = $entry;
    }

    $historyStmt = $pdo->prepare(
        "SELECT id_riwayat, id_transaksi, status_sebelumnya, status_baru, keterangan, waktu_ubah
         FROM tb_riwayat_status
         WHERE id_transaksi IN ($placeholders)
         ORDER BY waktu_ubah ASC, id_riwayat ASC"
    );
    $historyStmt->execute($ids);
    $histories = $historyStmt->fetchAll();

    $groupedHistory = [];
    foreach ($histories as $hist) {
        $tid = (int) $hist['id_transaksi'];
        $groupedHistory[$tid][] = [
            'id_riwayat' => (int) $hist['id_riwayat'],
            'id_transaksi' => $tid,
            'status_sebelumnya' => $hist['status_sebelumnya'],
            'status_baru' => $hist['status_baru'],
            'keterangan' => $hist['keterangan'],
            'waktu_ubah' => $hist['waktu_ubah'],
        ];
    }

    $result = [];
    foreach ($rows as $row) {
        $tid = (int) $row['id_transaksi'];
        $kotor = $groupedPhotos[$tid]['Kotor'] ?? [];
        $bersih = $groupedPhotos[$tid]['Bersih_Struk'] ?? [];

        $row['id_transaksi'] = $tid;
        $row['id_pelanggan'] = (int) $row['id_pelanggan'];
        $row['id_laundry'] = (int) $row['id_laundry'];
        $row['berat_kg'] = $row['berat_kg'] !== null ? (float) $row['berat_kg'] : null;
        $row['total_biaya'] = (int) $row['total_biaya'];
        $row['foto_kotor'] = $kotor;
        $row['foto_bersih'] = $bersih;
        $row['jumlah_foto_kotor'] = count($kotor);
        $row['jumlah_foto_bersih'] = count($bersih);
        $row['riwayat_status'] = $groupedHistory[$tid] ?? [];
        $result[] = $row;
    }

    return $result;
}

/**
 * Mengambil satu transaksi lengkap beserta relasi pelanggan, laundry, foto, dan riwayat status.
 */
function fetch_transaction_by_id(PDO $pdo, int $id): ?array
{
    $stmt = $pdo->prepare(
        'SELECT
            t.*,
            p.kode_pelanggan,
            p.nama_pelanggan,
            p.no_hp AS no_hp_pelanggan,
            p.alamat AS alamat_jemput,
            l.kode_laundry,
            l.nama_laundry,
            l.alamat AS alamat_laundry,
            l.no_hp AS no_hp_laundry
         FROM tb_transaksi t
         INNER JOIN tb_pelanggan p ON p.id_pelanggan = t.id_pelanggan
         INNER JOIN tb_laundry l ON l.id_laundry = t.id_laundry
         WHERE t.id_transaksi = :id
         LIMIT 1'
    );
    $stmt->execute([':id' => $id]);
    $row = $stmt->fetch();
    if (!$row) {
        return null;
    }

    $enriched = attach_photos_to_transactions($pdo, [$row]);
    return $enriched[0] ?? null;
}
