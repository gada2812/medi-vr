#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
if [ ! -x "$GODOT" ]; then
  GODOT="$(command -v godot || command -v godot4 || true)"
fi
if [ -z "$GODOT" ] || [ ! -x "$GODOT" ]; then
  echo 'Godot non trovato. Apri il progetto in Godot e usa Progetto > Esporta > WebXR.'
  read -r -p 'Invio per chiudere.'; exit 1
fi
if ! "$GODOT" --version | grep -q '^4\.6'; then
  echo 'Attenzione: il progetto è stato preparato per Godot 4.6. Usa i modelli della versione installata.'
fi
mkdir -p web_build
if "$GODOT" --headless --path . --editor --import --quit && "$GODOT" --headless --path . --export-release WebXR web_build/index.html && [ -s web_build/index.html ] && [ -s web_build/index.wasm ] && [ -s web_build/index.pck ]; then
  touch web_build/.nojekyll
  echo 'Esportazione completata: cartella web_build. Pubblicala su un hosting HTTPS.'
  open web_build
else
  echo 'Esportazione non riuscita. Controlla Editor > Gestisci modelli di esportazione e installa i template della tua versione di Godot.'
  read -r -p 'Invio per chiudere.'; exit 1
fi
read -r -p 'Invio per chiudere.'
