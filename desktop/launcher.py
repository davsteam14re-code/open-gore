"""OPEN GORE - launcher nativo para desktop (pywebview).

Abre o jogo (index.html) numa janela nativa do WebView2, sem barra de
navegador. Funciona tanto rodando do codigo-fonte quanto congelado
dentro do OpenGore.exe (PyInstaller).

Atalhos:
    F11 - alterna tela cheia
"""

from __future__ import annotations

import sys
from pathlib import Path

import webview


def resource_dir() -> Path:
    """Pasta que contem index.html, style.css, game.js e lib/."""
    if getattr(sys, "frozen", False):
        # PyInstaller (--onefile): os arquivos de --add-data vao para _MEIPASS.
        # O caminho pode conter acentos ("Projeto Padrao") - Path lida bem.
        return Path(getattr(sys, "_MEIPASS", Path(sys.executable).resolve().parent))
    # Rodando do fonte: desktop/launcher.py -> raiz do projeto (jogo-gore).
    return Path(__file__).resolve().parent.parent


class Api:
    """API exposta ao JavaScript da pagina."""

    def __init__(self) -> None:
        self.window: webview.Window | None = None

    def toggle_fullscreen(self) -> bool:
        if self.window is not None:
            self.window.toggle_fullscreen()
        return True


def main() -> None:
    root = resource_dir()
    index = root / "index.html"
    if not index.is_file():
        raise SystemExit(f"index.html nao encontrado em: {index}")

    api = Api()
    window = webview.create_window(
        "Open Gore",
        url=index.as_uri(),  # as_uri() codifica espacos e acentos corretamente
        width=1280,
        height=720,
        min_size=(960, 540),
        resizable=True,
        background_color="#0b0d11",
        js_api=api,
    )
    api.window = window

    def bind_keys() -> None:
        # F11 alterna tela cheia (o jogo nao usa F11 para outra coisa)
        window.evaluate_js(
            "window.addEventListener('keydown', (e) => {"
            "  if (e.key === 'F11') {"
            "    e.preventDefault();"
            "    window.pywebview?.api?.toggle_fullscreen();"
            "  }"
            "});"
        )

    window.events.loaded += bind_keys
    webview.start()  # bloqueia ate a janela ser fechada


if __name__ == "__main__":
    main()
