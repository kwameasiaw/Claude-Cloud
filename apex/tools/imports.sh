#!/bin/bash
# texture import policy: scanned tiles -> ASTC 4x4 + mips; world maps, noise -> lossless + mips
cd "$(dirname "$0")/../game"
for f in assets/tex/*.webp.import assets/props/*.webp.import; do sed -i 's/^compress\/mode=.*/compress\/mode=2/;s/^compress\/high_quality=.*/compress\/high_quality=true/;s/^mipmaps\/generate=.*/mipmaps\/generate=true/;s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' $f; done
for f in assets/worlds/*.webp.import assets/tex/noise.webp.import; do sed -i 's/^compress\/mode=.*/compress\/mode=1/;s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.92/;s/^mipmaps\/generate=.*/mipmaps\/generate=true/;s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' $f; done
for f in assets/worlds/*_fn.webp.import; do sed -i 's/^compress\/mode=.*/compress\/mode=2/;s/^compress\/high_quality=.*/compress\/high_quality=true/' $f; done
