"""Helpers planned for Procore sandbox discovery.

This module is intentionally side-effect free for the first FastAPI slice. The
next Procore phase should use these route names and response shapes to discover
company, project, and RFI manager IDs from the sandbox after OAuth tokens work.
"""

PROCORE_DISCOVERY_SEQUENCE = (
    "exchange_oauth_code",
    "refresh_expiring_token",
    "fetch_companies",
    "fetch_company_projects",
    "fetch_project_directory",
    "choose_default_rfi_manager",
)
