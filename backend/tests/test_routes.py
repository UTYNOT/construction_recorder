from __future__ import annotations

from obli_api.main import app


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
