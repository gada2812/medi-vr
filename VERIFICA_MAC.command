#!/bin/bash
cd "$(dirname "$0")" || exit 1
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
if [ ! -x "$GODOT" ]; then
  GODOT="$(command -v godot || command -v godot4)"
fi
if [ -z "$GODOT" ] || [ ! -x "$GODOT" ]; then
  echo 'Godot non trovato. Metti Godot.app in Applicazioni.'
  read -r -p 'Invio per chiudere.'; exit 1
fi
set -o pipefail
"$GODOT" --headless --path . --editor --import --quit 2>&1 | tee VERIFICA_IMPORT.log
if [ "$?" -eq 0 ]; then
  "$GODOT" --headless --path . --script res://tests/smoke_test.gd 2>&1 | tee VERIFICA_GIOCO.log
  RESULT=$?
else
  RESULT=1
fi
echo "Codice uscita: $RESULT. In caso di errori invia VERIFICA_IMPORT.log e VERIFICA_GIOCO.log."
read -r -p 'Invio per chiudere.'
exit "$RESULT"
