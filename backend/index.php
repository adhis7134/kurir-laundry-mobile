<?php

declare(strict_types=1);

require_once __DIR__ . '/config.php';

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Accept, X-Requested-With');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

$action = (string) ($_GET['action'] ?? 'ping');

try {
    if ($action === 'foto') {
        handle_serve_photo();
    }

    $pdo = get_pdo();

    match ($action) {
        'ping' => handle_ping($pdo),
        'dashboard' => handle_dashboard($pdo),
        'pelanggan_list' => handle_pelanggan_list($pdo),
        'pelanggan_save' => handle_pelanggan_save($pdo),
        'pelanggan_delete' => handle_pelanggan_delete($pdo),
        'laundry_list' => handle_laundry_list($pdo),
        'laundry_save' => handle_laundry_save($pdo),
        'laundry_delete' => handle_laundry_delete($pdo),
        'transaksi_list' => handle_transaksi_list($pdo),
        'transaksi_detail' => handle_transaksi_detail($pdo),
        'transaksi_create' => handle_transaksi_create($pdo),
        'transaksi_update' => handle_transaksi_update($pdo),
        'upload_foto' => handle_upload_foto($pdo),
        'hapus_foto' => handle_hapus_foto($pdo),
        'transaksi_delete' => handle_transaksi_delete($pdo),
        default => json_response(['status' => 'error', 'message' => 'Endpoint action tidak dikenal.'], 404),
    };
} catch (InvalidArgumentException $e) {
    json_response(['status' => 'error', 'message' => $e->getMessage()], 422);
} catch (Throwable $e) {
    json_response([
        'status' => 'error',
        'message' => 'Terjadi kesalahan server: ' . $e->getMessage(),
    ], 500);
}

function handle_ping(PDO $pdo): void
{
    $pdo->query('SELECT 1');
    json_response([
        'status' => 'ok',
        'message' => 'Kurir Laundry API terhubung ke db_kurir_laundry (5 tabel)',
        'server_time' => date('Y-m-d H:i:s'),
    ]);
}

function handle_serve_photo(): void
{
    $fileName = basename((string) ($_GET['file'] ?? ''));
    if ($fileName === '' || $fileName === '.' || $fileName === '..') {
        http_response_code(400);
        exit('Nama file tidak valid');
    }

    $path = ensure_upload_dir() . DIRECTORY_SEPARATOR . $fileName;
    if (!is_file($path)) {
        http_response_code(404);
        exit('Foto tidak ditemukan');
    }

    $finfo = new finfo(FILEINFO_MIME_TYPE);
    $mime = $finfo->file($path) ?: 'image/jpeg';
    header('Content-Type: ' . $mime);
    header('Content-Length: ' . filesize($path));
    header('Cache-Control: public, max-age=86400');
    readfile($path);
    exit;
}

function handle_dashboard(PDO $pdo): void
{
    $summary = $pdo->query(
        "SELECT
            COUNT(*) AS total_transaksi,
            SUM(CASE WHEN status = 'Dikirim ke Laundry' THEN 1 ELSE 0 END) AS dikirim,
            SUM(CASE WHEN status = 'Siap Diambil' THEN 1 ELSE 0 END) AS siap_diambil,
            SUM(CASE WHEN status = 'Selesai Diambil' THEN 1 ELSE 0 END) AS selesai,
            SUM(CASE WHEN status_bayar = 'Belum Lunas' AND status <> 'Selesai Diambil' THEN 1 ELSE 0 END) AS aktif_belum_lunas,
            SUM(CASE WHEN DATE(waktu_kirim) = CURDATE() THEN 1 ELSE 0 END) AS masuk_hari_ini,
            SUM(CASE WHEN DATE(waktu_ambil) = CURDATE() THEN 1 ELSE 0 END) AS selesai_hari_ini
         FROM tb_transaksi"
    )->fetch();

    $activeStmt = $pdo->query(
        "SELECT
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
         WHERE t.status <> 'Selesai Diambil'
         ORDER BY FIELD(t.status, 'Siap Diambil', 'Dikirim ke Laundry'), t.waktu_kirim DESC
         LIMIT 10"
    );
    $recentActive = attach_photos_to_transactions($pdo, $activeStmt->fetchAll());

    json_response([
        'status' => 'ok',
        'summary' => [
            'total_transaksi' => (int) ($summary['total_transaksi'] ?? 0),
            'dikirim' => (int) ($summary['dikirim'] ?? 0),
            'siap_diambil' => (int) ($summary['siap_diambil'] ?? 0),
            'selesai' => (int) ($summary['selesai'] ?? 0),
            'aktif_belum_lunas' => (int) ($summary['aktif_belum_lunas'] ?? 0),
            'masuk_hari_ini' => (int) ($summary['masuk_hari_ini'] ?? 0),
            'selesai_hari_ini' => (int) ($summary['selesai_hari_ini'] ?? 0),
        ],
        'recent_active' => $recentActive,
    ]);
}

function handle_pelanggan_list(PDO $pdo): void
{
    $stmt = $pdo->query(
        "SELECT
            p.id_pelanggan,
            p.kode_pelanggan,
            p.nama_pelanggan,
            p.no_hp,
            p.alamat,
            p.created_at,
            COUNT(t.id_transaksi) AS total_order,
            SUM(CASE WHEN t.status <> 'Selesai Diambil' AND t.id_transaksi IS NOT NULL THEN 1 ELSE 0 END) AS order_aktif
         FROM tb_pelanggan p
         LEFT JOIN tb_transaksi t ON t.id_pelanggan = p.id_pelanggan
         GROUP BY p.id_pelanggan, p.kode_pelanggan, p.nama_pelanggan, p.no_hp, p.alamat, p.created_at
         ORDER BY p.nama_pelanggan ASC"
    );

    $rows = array_map(static function (array $row): array {
        $row['id_pelanggan'] = (int) $row['id_pelanggan'];
        $row['total_order'] = (int) $row['total_order'];
        $row['order_aktif'] = (int) $row['order_aktif'];
        return $row;
    }, $stmt->fetchAll());

    json_response(['status' => 'ok', 'data' => $rows]);
}

function handle_pelanggan_save(PDO $pdo): void
{
    $data = read_request_data();
    $id = isset($data['id_pelanggan']) && $data['id_pelanggan'] !== '' ? (int) $data['id_pelanggan'] : 0;
    $nama = trim((string) ($data['nama_pelanggan'] ?? ''));
    $noHp = trim((string) ($data['no_hp'] ?? ''));
    $alamat = trim((string) ($data['alamat'] ?? ''));

    if ($nama === '') {
        throw new InvalidArgumentException('Nama pelanggan wajib diisi.');
    }

    if ($id > 0) {
        $stmt = $pdo->prepare(
            'UPDATE tb_pelanggan SET nama_pelanggan = :nama, no_hp = :no_hp, alamat = :alamat WHERE id_pelanggan = :id'
        );
        $stmt->execute([
            ':nama' => $nama,
            ':no_hp' => $noHp !== '' ? $noHp : null,
            ':alamat' => $alamat !== '' ? $alamat : null,
            ':id' => $id,
        ]);
    } else {
        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare(
                'INSERT INTO tb_pelanggan (kode_pelanggan, nama_pelanggan, no_hp, alamat) VALUES (:kode, :nama, :no_hp, :alamat)'
            );
            $stmt->execute([
                ':kode' => 'PLG-TMP-' . bin2hex(random_bytes(4)),
                ':nama' => $nama,
                ':no_hp' => $noHp !== '' ? $noHp : null,
                ':alamat' => $alamat !== '' ? $alamat : null,
            ]);
            $id = (int) $pdo->lastInsertId();
            $upd = $pdo->prepare('UPDATE tb_pelanggan SET kode_pelanggan = :kode WHERE id_pelanggan = :id');
            $upd->execute([':kode' => sprintf('PLG-%04d', $id), ':id' => $id]);
            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $e;
        }
    }

    $row = $pdo->prepare('SELECT * FROM tb_pelanggan WHERE id_pelanggan = :id LIMIT 1');
    $row->execute([':id' => $id]);
    $pelanggan = $row->fetch();
    if ($pelanggan) {
        $pelanggan['id_pelanggan'] = (int) $pelanggan['id_pelanggan'];
    }

    json_response([
        'status' => 'ok',
        'message' => 'Data pelanggan berhasil disimpan.',
        'data' => $pelanggan,
    ]);
}

function handle_pelanggan_delete(PDO $pdo): void
{
    $data = read_request_data();
    $id = (int) ($data['id_pelanggan'] ?? ($_GET['id'] ?? 0));
    if ($id <= 0) {
        throw new InvalidArgumentException('ID pelanggan tidak valid.');
    }

    $checkStmt = $pdo->prepare('SELECT COUNT(*) FROM tb_transaksi WHERE id_pelanggan = :id');
    $checkStmt->execute([':id' => $id]);
    if ((int) $checkStmt->fetchColumn() > 0) {
        json_response([
            'status' => 'error',
            'message' => 'Pelanggan ini masih memiliki riwayat transaksi (FK RESTRICT) dan tidak dapat dihapus.',
        ], 409);
    }

    $stmt = $pdo->prepare('DELETE FROM tb_pelanggan WHERE id_pelanggan = :id');
    $stmt->execute([':id' => $id]);
    json_response(['status' => 'ok', 'message' => 'Data pelanggan berhasil dihapus.']);
}

function handle_laundry_list(PDO $pdo): void
{
    $stmt = $pdo->query(
        "SELECT
            l.id_laundry,
            l.kode_laundry,
            l.nama_laundry,
            l.alamat,
            l.no_hp,
            l.created_at,
            COUNT(t.id_transaksi) AS total_order,
            SUM(CASE WHEN t.status <> 'Selesai Diambil' AND t.id_transaksi IS NOT NULL THEN 1 ELSE 0 END) AS order_aktif
         FROM tb_laundry l
         LEFT JOIN tb_transaksi t ON t.id_laundry = l.id_laundry
         GROUP BY l.id_laundry, l.kode_laundry, l.nama_laundry, l.alamat, l.no_hp, l.created_at
         ORDER BY l.nama_laundry ASC"
    );

    $rows = array_map(static function (array $row): array {
        $row['id_laundry'] = (int) $row['id_laundry'];
        $row['total_order'] = (int) $row['total_order'];
        $row['order_aktif'] = (int) $row['order_aktif'];
        return $row;
    }, $stmt->fetchAll());

    json_response(['status' => 'ok', 'data' => $rows]);
}

function handle_laundry_save(PDO $pdo): void
{
    $data = read_request_data();
    $id = isset($data['id_laundry']) && $data['id_laundry'] !== '' ? (int) $data['id_laundry'] : 0;
    $nama = trim((string) ($data['nama_laundry'] ?? ''));
    $alamat = trim((string) ($data['alamat'] ?? ''));
    $noHp = trim((string) ($data['no_hp'] ?? ''));

    if ($nama === '') {
        throw new InvalidArgumentException('Nama laundry wajib diisi.');
    }

    if ($id > 0) {
        $stmt = $pdo->prepare(
            'UPDATE tb_laundry SET nama_laundry = :nama, alamat = :alamat, no_hp = :no_hp WHERE id_laundry = :id'
        );
        $stmt->execute([
            ':nama' => $nama,
            ':alamat' => $alamat !== '' ? $alamat : null,
            ':no_hp' => $noHp !== '' ? $noHp : null,
            ':id' => $id,
        ]);
    } else {
        $pdo->beginTransaction();
        try {
            $stmt = $pdo->prepare(
                'INSERT INTO tb_laundry (kode_laundry, nama_laundry, alamat, no_hp) VALUES (:kode, :nama, :alamat, :no_hp)'
            );
            $stmt->execute([
                ':kode' => 'LND-TMP-' . bin2hex(random_bytes(4)),
                ':nama' => $nama,
                ':alamat' => $alamat !== '' ? $alamat : null,
                ':no_hp' => $noHp !== '' ? $noHp : null,
            ]);
            $id = (int) $pdo->lastInsertId();
            $upd = $pdo->prepare('UPDATE tb_laundry SET kode_laundry = :kode WHERE id_laundry = :id');
            $upd->execute([':kode' => sprintf('LND-%04d', $id), ':id' => $id]);
            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $e;
        }
    }

    $row = $pdo->prepare('SELECT * FROM tb_laundry WHERE id_laundry = :id LIMIT 1');
    $row->execute([':id' => $id]);
    $laundry = $row->fetch();
    if ($laundry) {
        $laundry['id_laundry'] = (int) $laundry['id_laundry'];
    }

    json_response([
        'status' => 'ok',
        'message' => 'Data mitra laundry berhasil disimpan.',
        'data' => $laundry,
    ]);
}

function handle_laundry_delete(PDO $pdo): void
{
    $data = read_request_data();
    $id = (int) ($data['id_laundry'] ?? ($_GET['id'] ?? 0));
    if ($id <= 0) {
        throw new InvalidArgumentException('ID laundry tidak valid.');
    }

    $checkStmt = $pdo->prepare('SELECT COUNT(*) FROM tb_transaksi WHERE id_laundry = :id');
    $checkStmt->execute([':id' => $id]);
    if ((int) $checkStmt->fetchColumn() > 0) {
        json_response([
            'status' => 'error',
            'message' => 'Mitra laundry ini masih memiliki riwayat transaksi (FK RESTRICT) dan tidak dapat dihapus.',
        ], 409);
    }

    $stmt = $pdo->prepare('DELETE FROM tb_laundry WHERE id_laundry = :id');
    $stmt->execute([':id' => $id]);
    json_response(['status' => 'ok', 'message' => 'Mitra laundry berhasil dihapus.']);
}

function handle_transaksi_list(PDO $pdo): void
{
    $status = trim((string) ($_GET['status'] ?? ''));
    $idLaundry = (int) ($_GET['id_laundry'] ?? 0);
    $idPelanggan = (int) ($_GET['id_pelanggan'] ?? 0);
    $query = trim((string) ($_GET['q'] ?? ''));
    $limit = max(1, min(100, (int) ($_GET['limit'] ?? 50)));
    $offset = max(0, (int) ($_GET['offset'] ?? 0));

    $where = [];
    $params = [];

    if ($status === 'aktif') {
        $where[] = "t.status <> 'Selesai Diambil'";
    } elseif ($status !== '' && in_array($status, VALID_STATUS, true)) {
        $where[] = 't.status = :status';
        $params[':status'] = $status;
    }

    if ($idLaundry > 0) {
        $where[] = 't.id_laundry = :id_laundry';
        $params[':id_laundry'] = $idLaundry;
    }

    if ($idPelanggan > 0) {
        $where[] = 't.id_pelanggan = :id_pelanggan';
        $params[':id_pelanggan'] = $idPelanggan;
    }

    if ($query !== '') {
        $where[] = '(t.kode_transaksi LIKE :q1 OR p.kode_pelanggan LIKE :q2 OR p.nama_pelanggan LIKE :q3 OR t.catatan_pakaian LIKE :q4 OR l.nama_laundry LIKE :q5 OR p.no_hp LIKE :q6)';
        $like = '%' . $query . '%';
        $params[':q1'] = $like;
        $params[':q2'] = $like;
        $params[':q3'] = $like;
        $params[':q4'] = $like;
        $params[':q5'] = $like;
        $params[':q6'] = $like;
    }

    $whereSql = $where ? ('WHERE ' . implode(' AND ', $where)) : '';

    $sql = "SELECT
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
            $whereSql
            ORDER BY t.waktu_kirim DESC, t.id_transaksi DESC
            LIMIT :limit OFFSET :offset";

    $stmt = $pdo->prepare($sql);
    foreach ($params as $key => $val) {
        $stmt->bindValue($key, $val);
    }
    $stmt->bindValue(':limit', $limit, PDO::PARAM_INT);
    $stmt->bindValue(':offset', $offset, PDO::PARAM_INT);
    $stmt->execute();

    $items = attach_photos_to_transactions($pdo, $stmt->fetchAll());
    json_response(['status' => 'ok', 'data' => $items]);
}

function handle_transaksi_detail(PDO $pdo): void
{
    $id = (int) ($_GET['id'] ?? 0);
    if ($id <= 0) {
        throw new InvalidArgumentException('ID transaksi tidak valid.');
    }

    $item = fetch_transaction_by_id($pdo, $id);
    if ($item === null) {
        json_response(['status' => 'error', 'message' => 'Transaksi tidak ditemukan.'], 404);
    }

    json_response(['status' => 'ok', 'data' => $item]);
}

function handle_transaksi_create(PDO $pdo): void
{
    $data = read_request_data();
    $idLaundry = (int) ($data['id_laundry'] ?? 0);
    $catatan = trim((string) ($data['catatan_pakaian'] ?? ''));
    $beratRaw = $data['berat_kg'] ?? null;
    $beratKg = ($beratRaw !== null && $beratRaw !== '') ? (float) $beratRaw : null;
    $totalBiaya = isset($data['total_biaya']) && $data['total_biaya'] !== '' ? max(0, (int) $data['total_biaya']) : 0;
    $statusBayar = (string) ($data['status_bayar'] ?? 'Belum Lunas');
    $status = (string) ($data['status'] ?? 'Dikirim ke Laundry');
    $clientUid = trim((string) ($data['client_uid'] ?? ''));
    $waktuKirim = trim((string) ($data['waktu_kirim'] ?? ''));

    if ($idLaundry <= 0) {
        throw new InvalidArgumentException('Tujuan laundry wajib dipilih.');
    }
    if (!in_array($statusBayar, VALID_BAYAR, true)) {
        $statusBayar = 'Belum Lunas';
    }
    if (!in_array($status, VALID_STATUS, true)) {
        $status = 'Dikirim ke Laundry';
    }

    if ($clientUid !== '') {
        $existingStmt = $pdo->prepare('SELECT id_transaksi FROM tb_transaksi WHERE client_uid = :uid LIMIT 1');
        $existingStmt->execute([':uid' => $clientUid]);
        $existingId = $existingStmt->fetchColumn();
        if ($existingId) {
            $existing = fetch_transaction_by_id($pdo, (int) $existingId);
            json_response([
                'status' => 'ok',
                'message' => 'Transaksi sudah tersinkron sebelumnya.',
                'data' => $existing,
            ]);
        }
    }

    $laundryCheck = $pdo->prepare('SELECT id_laundry FROM tb_laundry WHERE id_laundry = :id LIMIT 1');
    $laundryCheck->execute([':id' => $idLaundry]);
    if (!$laundryCheck->fetchColumn()) {
        throw new InvalidArgumentException('Tujuan laundry tidak ditemukan.');
    }

    $pdo->beginTransaction();
    try {
        $idPelanggan = resolve_or_create_pelanggan($pdo, $data);

        $waktuKirimVal = ($waktuKirim !== '' && strtotime($waktuKirim) !== false)
            ? date('Y-m-d H:i:s', strtotime($waktuKirim))
            : date('Y-m-d H:i:s');
        $waktuAmbilVal = ($status === 'Selesai Diambil') ? date('Y-m-d H:i:s') : null;

        $insert = $pdo->prepare(
            'INSERT INTO tb_transaksi (
                kode_transaksi, client_uid, id_pelanggan, id_laundry,
                catatan_pakaian, berat_kg, total_biaya, status_bayar, status, waktu_kirim, waktu_ambil
             ) VALUES (
                :kode_transaksi, :client_uid, :id_pelanggan, :id_laundry,
                :catatan_pakaian, :berat_kg, :total_biaya, :status_bayar, :status, :waktu_kirim, :waktu_ambil
             )'
        );

        $insert->execute([
            ':kode_transaksi' => 'TRX-TMP-' . bin2hex(random_bytes(4)),
            ':client_uid' => $clientUid !== '' ? $clientUid : null,
            ':id_pelanggan' => $idPelanggan,
            ':id_laundry' => $idLaundry,
            ':catatan_pakaian' => $catatan !== '' ? $catatan : null,
            ':berat_kg' => $beratKg,
            ':total_biaya' => $totalBiaya,
            ':status_bayar' => $statusBayar,
            ':status' => $status,
            ':waktu_kirim' => $waktuKirimVal,
            ':waktu_ambil' => $waktuAmbilVal,
        ]);

        $transaksiId = (int) $pdo->lastInsertId();
        $kodeTransaksi = sprintf('TRX-%s-%04d', date('Ymd', strtotime($waktuKirimVal)), $transaksiId);
        $updKode = $pdo->prepare('UPDATE tb_transaksi SET kode_transaksi = :kode WHERE id_transaksi = :id');
        $updKode->execute([':kode' => $kodeTransaksi, ':id' => $transaksiId]);

        $rawKategori = (string) ($data['kategori_foto'] ?? 'Kotor');
        $kategori = in_array($rawKategori, VALID_KATEGORI_FOTO, true) ? $rawKategori : 'Kotor';

        $uploadedFiles = normalize_uploaded_files('foto');
        $base64List = is_array($data['foto_pakaian'] ?? null) ? $data['foto_pakaian'] : [];
        save_transaction_photos($pdo, $transaksiId, $kategori, $uploadedFiles, $base64List);

        record_status_history($pdo, $transaksiId, null, $status, 'Order cucian dicatat');

        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }

    json_response([
        'status' => 'ok',
        'message' => 'Transaksi cucian berhasil disimpan.',
        'data' => fetch_transaction_by_id($pdo, $transaksiId),
    ], 201);
}

function handle_transaksi_update(PDO $pdo): void
{
    $data = read_request_data();
    $id = (int) ($data['id_transaksi'] ?? 0);
    if ($id <= 0) {
        throw new InvalidArgumentException('ID transaksi tidak valid.');
    }

    $current = fetch_transaction_by_id($pdo, $id);
    if ($current === null) {
        json_response(['status' => 'error', 'message' => 'Transaksi tidak ditemukan.'], 404);
    }

    $pdo->beginTransaction();
    try {
        $pelangganId = (int) $current['id_pelanggan'];
        if (array_key_exists('id_pelanggan', $data) && (int) $data['id_pelanggan'] > 0) {
            $pelangganId = (int) $data['id_pelanggan'];
        }

        $pelangganFields = [];
        $pelangganParams = [':pid' => $pelangganId];
        if (array_key_exists('nama_pelanggan', $data)) {
            $nama = trim((string) $data['nama_pelanggan']);
            if ($nama === '') {
                throw new InvalidArgumentException('Nama pelanggan tidak boleh kosong.');
            }
            $pelangganFields[] = 'nama_pelanggan = :nama';
            $pelangganParams[':nama'] = $nama;
        }
        if (array_key_exists('no_hp_pelanggan', $data)) {
            $hp = trim((string) $data['no_hp_pelanggan']);
            $pelangganFields[] = 'no_hp = :no_hp';
            $pelangganParams[':no_hp'] = $hp !== '' ? $hp : null;
        }
        if (array_key_exists('alamat_jemput', $data)) {
            $alamat = trim((string) $data['alamat_jemput']);
            $pelangganFields[] = 'alamat = :alamat';
            $pelangganParams[':alamat'] = $alamat !== '' ? $alamat : null;
        }
        if (!empty($pelangganFields)) {
            $pStmt = $pdo->prepare('UPDATE tb_pelanggan SET ' . implode(', ', $pelangganFields) . ' WHERE id_pelanggan = :pid');
            $pStmt->execute($pelangganParams);
        }

        $fields = [];
        $params = [':id' => $id];

        if ($pelangganId !== (int) $current['id_pelanggan']) {
            $fields[] = 'id_pelanggan = :id_pelanggan';
            $params[':id_pelanggan'] = $pelangganId;
        }
        if (array_key_exists('id_laundry', $data)) {
            $fields[] = 'id_laundry = :id_laundry';
            $params[':id_laundry'] = (int) $data['id_laundry'];
        }
        if (array_key_exists('catatan_pakaian', $data)) {
            $catatan = trim((string) $data['catatan_pakaian']);
            $fields[] = 'catatan_pakaian = :catatan_pakaian';
            $params[':catatan_pakaian'] = $catatan !== '' ? $catatan : null;
        }
        if (array_key_exists('berat_kg', $data)) {
            $berat = $data['berat_kg'];
            $fields[] = 'berat_kg = :berat_kg';
            $params[':berat_kg'] = ($berat !== null && $berat !== '') ? (float) $berat : null;
        }
        if (array_key_exists('total_biaya', $data)) {
            $fields[] = 'total_biaya = :total_biaya';
            $params[':total_biaya'] = max(0, (int) $data['total_biaya']);
        }
        if (array_key_exists('status_bayar', $data)) {
            $bayar = (string) $data['status_bayar'];
            if (!in_array($bayar, VALID_BAYAR, true)) {
                throw new InvalidArgumentException('Status bayar tidak valid.');
            }
            $fields[] = 'status_bayar = :status_bayar';
            $params[':status_bayar'] = $bayar;
        }

        $statusChangedTo = null;
        if (array_key_exists('status', $data)) {
            $status = (string) $data['status'];
            if (!in_array($status, VALID_STATUS, true)) {
                throw new InvalidArgumentException('Status transaksi tidak valid.');
            }
            $fields[] = 'status = :status';
            $params[':status'] = $status;

            if ($status === 'Selesai Diambil') {
                $fields[] = 'waktu_ambil = COALESCE(waktu_ambil, NOW())';
            } else {
                $fields[] = 'waktu_ambil = NULL';
            }

            if ($status !== $current['status']) {
                $statusChangedTo = $status;
            }
        }

        if (!empty($fields)) {
            $sql = 'UPDATE tb_transaksi SET ' . implode(', ', $fields) . ' WHERE id_transaksi = :id';
            $stmt = $pdo->prepare($sql);
            $stmt->execute($params);
        }

        if ($statusChangedTo !== null) {
            $ket = isset($data['keterangan_status']) ? (string) $data['keterangan_status'] : 'Status diperbarui';
            record_status_history($pdo, $id, $current['status'], $statusChangedTo, $ket);
        }

        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }

    json_response([
        'status' => 'ok',
        'message' => 'Data transaksi berhasil diperbarui.',
        'data' => fetch_transaction_by_id($pdo, $id),
    ]);
}

function handle_upload_foto(PDO $pdo): void
{
    $data = read_request_data();
    $id = (int) ($data['id_transaksi'] ?? 0);
    $kategori = (string) ($data['kategori_foto'] ?? 'Bersih_Struk');

    if ($id <= 0) {
        throw new InvalidArgumentException('ID transaksi tidak valid.');
    }
    if (!in_array($kategori, VALID_KATEGORI_FOTO, true)) {
        throw new InvalidArgumentException('Kategori foto harus Kotor atau Bersih_Struk.');
    }

    $current = fetch_transaction_by_id($pdo, $id);
    if ($current === null) {
        json_response(['status' => 'error', 'message' => 'Transaksi tidak ditemukan.'], 404);
    }

    $uploadedFiles = normalize_uploaded_files('foto');
    $base64List = is_array($data['foto_base64'] ?? null) ? $data['foto_base64'] : [];

    $pdo->beginTransaction();
    try {
        $saved = save_transaction_photos($pdo, $id, $kategori, $uploadedFiles, $base64List);
        if (empty($saved)) {
            throw new InvalidArgumentException('Tidak ada foto valid yang diunggah.');
        }

        $updates = [];
        $params = [':id' => $id];
        $statusChangedTo = null;

        if (!empty($data['status']) && in_array((string) $data['status'], VALID_STATUS, true)) {
            $newStatus = (string) $data['status'];
            $updates[] = 'status = :status';
            $params[':status'] = $newStatus;
            if ($newStatus === 'Selesai Diambil') {
                $updates[] = 'waktu_ambil = COALESCE(waktu_ambil, NOW())';
            }
            if ($newStatus !== $current['status']) {
                $statusChangedTo = $newStatus;
            }
        }
        if (!empty($data['status_bayar']) && in_array((string) $data['status_bayar'], VALID_BAYAR, true)) {
            $updates[] = 'status_bayar = :status_bayar';
            $params[':status_bayar'] = (string) $data['status_bayar'];
        }
        if (array_key_exists('total_biaya', $data) && $data['total_biaya'] !== '') {
            $updates[] = 'total_biaya = :total_biaya';
            $params[':total_biaya'] = max(0, (int) $data['total_biaya']);
        }
        if (array_key_exists('berat_kg', $data) && $data['berat_kg'] !== '') {
            $updates[] = 'berat_kg = :berat_kg';
            $params[':berat_kg'] = (float) $data['berat_kg'];
        }

        if (!empty($updates)) {
            $stmt = $pdo->prepare('UPDATE tb_transaksi SET ' . implode(', ', $updates) . ' WHERE id_transaksi = :id');
            $stmt->execute($params);
        }

        if ($statusChangedTo !== null) {
            record_status_history(
                $pdo,
                $id,
                $current['status'],
                $statusChangedTo,
                'Upload ' . count($saved) . ' foto ' . $kategori
            );
        }

        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }

    json_response([
        'status' => 'ok',
        'message' => count($saved) . ' foto berhasil diunggah.',
        'uploaded' => $saved,
        'data' => fetch_transaction_by_id($pdo, $id),
    ]);
}

function handle_hapus_foto(PDO $pdo): void
{
    $data = read_request_data();
    $idFoto = (int) ($data['id_foto'] ?? ($_GET['id_foto'] ?? 0));
    if ($idFoto <= 0) {
        throw new InvalidArgumentException('ID foto tidak valid.');
    }

    $stmt = $pdo->prepare('SELECT id_foto, id_transaksi, nama_file_foto FROM tb_foto_cucian WHERE id_foto = :id LIMIT 1');
    $stmt->execute([':id' => $idFoto]);
    $foto = $stmt->fetch();
    if (!$foto) {
        json_response(['status' => 'error', 'message' => 'Foto tidak ditemukan.'], 404);
    }

    $delStmt = $pdo->prepare('DELETE FROM tb_foto_cucian WHERE id_foto = :id');
    $delStmt->execute([':id' => $idFoto]);

    $filePath = ensure_upload_dir() . DIRECTORY_SEPARATOR . basename($foto['nama_file_foto']);
    if (is_file($filePath)) {
        @unlink($filePath);
    }

    json_response([
        'status' => 'ok',
        'message' => 'Foto berhasil dihapus.',
        'data' => fetch_transaction_by_id($pdo, (int) $foto['id_transaksi']),
    ]);
}

function handle_transaksi_delete(PDO $pdo): void
{
    $data = read_request_data();
    $id = (int) ($data['id_transaksi'] ?? ($_GET['id'] ?? 0));
    if ($id <= 0) {
        throw new InvalidArgumentException('ID transaksi tidak valid.');
    }

    $photoStmt = $pdo->prepare('SELECT nama_file_foto FROM tb_foto_cucian WHERE id_transaksi = :id');
    $photoStmt->execute([':id' => $id]);
    $photos = $photoStmt->fetchAll();

    $delStmt = $pdo->prepare('DELETE FROM tb_transaksi WHERE id_transaksi = :id');
    $delStmt->execute([':id' => $id]);

    if ($delStmt->rowCount() === 0) {
        json_response(['status' => 'error', 'message' => 'Transaksi tidak ditemukan.'], 404);
    }

    $uploadDir = ensure_upload_dir();
    foreach ($photos as $photo) {
        $filePath = $uploadDir . DIRECTORY_SEPARATOR . basename($photo['nama_file_foto']);
        if (is_file($filePath)) {
            @unlink($filePath);
        }
    }

    json_response(['status' => 'ok', 'message' => 'Transaksi, riwayat status, dan fotonya berhasil dihapus.']);
}
