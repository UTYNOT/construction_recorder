from __future__ import annotations

from obli_api.main import _content_disposition, _entry_attachments, _map_status, app


def _paths() -> set[str]:
    return {route.path for route in app.routes}


def test_procore_routes_registered():
    paths = _paths()
    # People sources the app's pickers rely on.
    assert "/api/procore/rfi-managers" in paths
    assert "/api/procore/directory" in paths
    # Core RFI + project routes stay present.
    assert "/api/procore/projects" in paths
    assert "/api/procore/rfis" in paths
    # Office-response attachment download proxy.
    assert "/api/procore/rfis/{rfi_id}/attachments/{attachment_id}" in paths


def test_map_status_includes_thread_attachments():
    rfi = {
        "status": "open",
        "questions": [
            {
                "id": 1,
                "plain_text_body": "Confirm material?",
                "answers": [
                    {
                        "id": 2,
                        "plain_text_body": "See attached.",
                        "attachments": [
                            {"id": 99, "name": "detail.pdf", "url": "https://sandbox.procore.com/x"},
                        ],
                    }
                ],
            }
        ],
    }
    thread = _map_status(rfi)["data"]["thread"]
    assert thread[0]["attachments"] == []  # the question
    answer_atts = thread[1]["attachments"]
    assert answer_atts == [{"id": "99", "filename": "detail.pdf", "contentType": "application/pdf", "viewable": False}]


def test_entry_attachments_prefers_filename_then_name():
    out = _entry_attachments({"attachments": [{"id": 7, "filename": "a.png"}, {"id": 8, "name": "b.PDF"}]})
    assert out[0]["contentType"] == "image/png"
    assert out[1]["filename"] == "b.PDF" and out[1]["contentType"] == "application/pdf"


def test_content_disposition_handles_unicode_filenames():
    # A narrow no-break space (U+202F) would break a raw latin-1 header.
    header = _content_disposition("Screenshot final.png")
    header.encode("latin-1")  # must not raise
    assert "filename*=UTF-8''" in header
