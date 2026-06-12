from __future__ import annotations

import uvicorn

from obli_api.config import get_settings


if __name__ == "__main__":
    settings = get_settings()
    uvicorn.run("obli_api.main:app", host="127.0.0.1", port=settings.port, reload=False)
