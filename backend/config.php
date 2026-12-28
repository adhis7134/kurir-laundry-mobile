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
 * Menggabungkan list transaksi dengan foto kotor & foto bersih/struk dalam satu query batch.
 */
function attach_photos_to_transactions(PDO $pdo, array $rows): array
{
    if (empty($rows)) {
        return [];
    }

    $ids = array_map(static fn(array $r): int => (int) $r['id_transaksi'], $rows);
    $placeholders = implode(',', array_fill(0, count($ids), '?'));

    $stmt = $pdo->prepare(
        "SELECT id_foto, id_transaksi, nama_file_foto, kategori_foto, waktu_foto
         FROM tb_foto_cucian
         WHERE id_transaksi IN ($placeholders)
         ORDER BY waktu_foto ASC, id_foto ASC"
    );
    $stmt->execute($ids);
    $photos = $stmt->fetchAll();

    $grouped = [];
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
        if (!isset($grouped[$tid])) {
            $grouped[$tid] = ['Kotor' => [], 'Bersih_Struk' => []];
        }
        $grouped[$tid][$photo['kategori_foto']][] = $entry;
    }

    $result = [];
    foreach ($rows as $row) {
        $tid = (int) $row['id_transaksi'];
        $kotor = $grouped[$tid]['Kotor'] ?? [];
        $bersih = $grouped[$tid]['Bersih_Struk'] ?? [];

        $row['id_transaksi'] = $tid;
        $row['id_laundry'] = (int) $row['id_laundry'];
        $row['berat_kg'] = $row['berat_kg'] !== null ? (float) $row['berat_kg'] : null;
        $row['total_biaya'] = (int) $row['total_biaya'];
        $row['foto_kotor'] = $kotor;
        $row['foto_bersih'] = $bersih;
        $row['jumlah_foto_kotor'] = count($kotor);
        $row['jumlah_foto_bersih'] = count($bersih);
        $result[] = $row;
    }

    return $result;
}

/**
 * Mengambil satu transaksi lengkap beserta daftar foto.
 */
function fetch_transaction_by_id(PDO $pdo, int $id): ?array
{
    $stmt = $pdo->prepare(
        'SELECT t.*, l.nama_laundry, l.alamat AS alamat_laundry, l.no_hp AS no_hp_laundry
         FROM tb_transaksi t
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
