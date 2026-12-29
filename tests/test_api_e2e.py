import base64
import json
import mimetypes
import urllib.error
import urllib.parse
import urllib.request
import uuid

BASE = "http://127.0.0.1/kurir-laundry-api/index.php"
PNG_1X1 = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
)


def call_get(action: str, params: dict | None = None):
    q = {"action": action, **(params or {})}
    url = f"{BASE}?{urllib.parse.urlencode(q)}"
    with urllib.request.urlopen(url, timeout=10) as resp:
        return resp.status, json.loads(resp.read().decode("utf-8"))


def call_json(action: str, payload: dict):
    url = f"{BASE}?action={urllib.parse.quote(action)}"
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url, data=data, headers={"Content-Type": "application/json"}, method="POST"
    )
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8"))


def call_multipart(action: str, fields: dict, files: list[tuple[str, str, bytes]]):
    boundary = f"----Boundary{uuid.uuid4().hex}"
    body = bytearray()
    for k, v in fields.items():
        body.extend(f"--{boundary}\r\n".encode())
        body.extend(f'Content-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    for field_name, filename, content in files:
        ctype = mimetypes.guess_type(filename)[0] or "image/png"
        body.extend(f"--{boundary}\r\n".encode())
        body.extend(
            f'Content-Disposition: form-data; name="{field_name}"; filename="{filename}"\r\n'.encode()
        )
        body.extend(f"Content-Type: {ctype}\r\n\r\n".encode())
        body.extend(content)
        body.extend(b"\r\n")
    body.extend(f"--{boundary}--\r\n".encode())

    url = f"{BASE}?action={urllib.parse.quote(action)}"
    req = urllib.request.Request(
        url,
        data=bytes(body),
        headers={"Content-Type": f"multipart/form-data; boundary={boundary}"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"HTTP {e.code}: {e.read().decode('utf-8')}") from e


def main():
    status, ping = call_get("ping")
    assert status == 200 and ping["status"] == "ok", ping

    status, laundries = call_get("laundry_list")
    assert status == 200 and len(laundries["data"]) >= 2, laundries
    assert laundries["data"][0]["kode_laundry"].startswith("LND-"), laundries

    status, customers = call_get("pelanggan_list")
    assert status == 200 and len(customers["data"]) >= 1, customers

    # Test create laundry & pelanggan
    _, new_laundry = call_json(
        "laundry_save",
        {"nama_laundry": "Laundry Uji", "alamat": "Jl. Tes", "no_hp": "08123"},
    )
    laundry_id = new_laundry["data"]["id_laundry"]
    assert new_laundry["data"]["kode_laundry"].startswith("LND-"), new_laundry

    _, new_cust = call_json(
        "pelanggan_save",
        {"nama_pelanggan": "Pelanggan Uji E2E", "no_hp": "0812999", "alamat": "Blok A"},
    )
    pelanggan_id = new_cust["data"]["id_pelanggan"]
    assert new_cust["data"]["kode_pelanggan"].startswith("PLG-"), new_cust

    # Test create transaction with dirty photo + client_uid idempotency
    uid = str(uuid.uuid4())
    status, created = call_multipart(
        "transaksi_create",
        {
            "id_pelanggan": str(pelanggan_id),
            "nama_pelanggan": "Pelanggan Uji E2E",
            "id_laundry": str(laundry_id),
            "catatan_pakaian": "2 kemeja, 1 celana",
            "berat_kg": "2.5",
            "total_biaya": "15000",
            "status_bayar": "Belum Lunas",
            "client_uid": uid,
        },
        [("foto[]", "kotor1.png", PNG_1X1)],
    )
    assert status == 201 and created["data"]["jumlah_foto_kotor"] == 1, created
    tx_id = created["data"]["id_transaksi"]
    assert created["data"]["kode_transaksi"].startswith("TRX-"), created["data"]
    assert created["data"]["id_pelanggan"] == pelanggan_id, created["data"]
    assert len(created["data"]["riwayat_status"]) == 1, created["data"]

    # Test FK RESTRICT prevents deleting customer/laundry that still has transactions
    restrict_code, _ = call_json("pelanggan_delete", {"id_pelanggan": pelanggan_id})
    assert restrict_code == 409, restrict_code
    restrict_lnd_code, _ = call_json("laundry_delete", {"id_laundry": laundry_id})
    assert restrict_lnd_code == 409, restrict_lnd_code

    # Test idempotency retry with same client_uid
    _, retry = call_multipart(
        "transaksi_create",
        {
            "nama_pelanggan": "Pelanggan Uji E2E",
            "id_laundry": str(laundry_id),
            "client_uid": uid,
        },
        [],
    )
    assert retry["data"]["id_transaksi"] == tx_id, retry

    # Test status update records history
    _, moved = call_json(
        "transaksi_update",
        {"id_transaksi": tx_id, "status": "Siap Diambil"},
    )
    assert len(moved["data"]["riwayat_status"]) == 2, moved["data"]

    # Test upload clean photo + complete status
    status, uploaded = call_multipart(
        "upload_foto",
        {
            "id_transaksi": str(tx_id),
            "kategori_foto": "Bersih_Struk",
            "status": "Selesai Diambil",
            "status_bayar": "Lunas",
        },
        [("foto[]", "bersih1.png", PNG_1X1)],
    )
    assert status == 200
    tx_data = uploaded["data"]
    assert tx_data["status"] == "Selesai Diambil"
    assert tx_data["status_bayar"] == "Lunas"
    assert tx_data["waktu_ambil"] is not None
    assert tx_data["jumlah_foto_kotor"] == 1
    assert tx_data["jumlah_foto_bersih"] == 1
    assert len(tx_data["riwayat_status"]) == 3, tx_data

    # Verify both photos are downloadable from ?action=foto&file=...
    for photo in tx_data["foto_kotor"] + tx_data["foto_bersih"]:
        foto_url = f"{BASE}?action=foto&file={urllib.parse.quote(photo['nama_file_foto'])}"
        with urllib.request.urlopen(foto_url, timeout=10) as resp:
            assert resp.status == 200 and resp.read() == PNG_1X1

    # Verify dashboard counts
    _, dash = call_get("dashboard")
    assert dash["summary"]["selesai"] >= 1, dash

    # Cleanup test data
    _, del_tx = call_json("transaksi_delete", {"id_transaksi": tx_id})
    assert del_tx["status"] == "ok"
    _, del_cust = call_json("pelanggan_delete", {"id_pelanggan": pelanggan_id})
    assert del_cust["status"] == "ok"
    _, del_laundry = call_json("laundry_delete", {"id_laundry": laundry_id})
    assert del_laundry["status"] == "ok"

    print("ALL 5-TABLE API E2E CHECKS PASSED")


if __name__ == "__main__":
    main()
