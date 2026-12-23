#!/bin/bash
# web_project.sh <dir> : make a browser copy of game/ (WebGL renderer, GPU-neutral Basis textures, smaller maps)
set -e; A="$(cd "$(dirname "$0")/.." && pwd)"; O="$1"; [ -n "$O" ] || { echo "usage: web_project.sh <empty or previous output dir>"; exit 1; }
mkdir -p "$O"; cp -ru "$A/game/." "$O/"; cp "$A/game/project.godot" "$A/game/export_presets.cfg" "$O/"; cd "$O"
sed -i 's/rendering_method="forward_plus"/rendering_method="gl_compatibility"/;s/"Forward Plus"/"GL Compatibility"/;s/window\/size\/mode=3/window\/size\/mode=0/;s/physics_ticks_per_second=120/physics_ticks_per_second=120/' project.godot
for f in $(cd "$A/game"; ls assets/tex/*.webp.import assets/props/*.webp.import assets/worlds/*.webp.import); do
	cp "$A/game/$f" "$f.new"; if grep -q '^compress/mode=2' "$f.new"; then sed -i 's/^compress\/mode=.*/compress\/mode=4/;s/^compress\/high_quality=.*/compress\/high_quality=false/;s/^compress\/uastc_level=.*/compress\/uastc_level=0/;s/^compress\/rdo_quality_loss=.*/compress\/rdo_quality_loss=1.0/' "$f.new"; fi
	case "$f" in *asphalt_n*) ;; assets/tex/*_n.webp.import) sed -i 's/^process\/size_limit=.*/process\/size_limit=512/' "$f.new";; assets/worlds/*_n.webp.import|assets/worlds/*_fn.webp.import) sed -i 's/^process\/size_limit=.*/process\/size_limit=1024/' "$f.new";; esac
	[ -f "$f.web" ] && cmp -s "$f.new" "$f.web" && { rm "$f.new"; continue; }; cp "$f.new" "$f.web"; mv "$f.new" "$f"
done
cat > export_presets.cfg <<'P'
[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.bin,*.json,*.txt"
exclude_filter="t.gd,scripts/inputtest.gd,scripts/simtest.gd,scripts/pad.gd,scripts/shot.gd,shot.tscn,scripts/soak.gd,scripts/novice.gd,scripts/pull.gd,scripts/steertest.gd,*.web"
export_path=""
script_export_mode=2

[preset.0.options]
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
P
