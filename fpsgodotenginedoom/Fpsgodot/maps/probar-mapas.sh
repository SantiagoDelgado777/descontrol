#!/bin/bash
cd /home/oem/Desktop/nuevo-proyecto-de-juego/fpsgodotenginedoom/Fpsgodot/maps

echo "=== Probando mapa funcional básico ==="
~/DevTools/TrenchBroom/TrenchBroom.AppImage "$(pwd)/mapa-funcional.map" &
sleep 2
pkill TrenchBroom

echo "=== Probando mapa con texturas ==="
~/DevTools/TrenchBroom/TrenchBroom.AppImage "$(pwd)/mapa-texturas.map" &
sleep 2
pkill TrenchBroom

echo "=== Probando mapa con puerta ==="
~/DevTools/TrenchBroom/TrenchBroom.AppImage "$(pwd)/mapa-puerta.map" &
