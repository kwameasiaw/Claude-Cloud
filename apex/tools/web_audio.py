# web_audio.py <index.js> : make looping sounds seamless in the browser build of Godot 4.7
# Godot restarts a loop from script each time it ends (from its first offset, with a fresh copy of the sound) and has every
# sound report its position hundreds of times a second. The browser can loop by itself, so let it.
import sys
f=sys.argv[1]; s=open(f).read()
for a,b in [
 ('getAudioBuffer(){return this._duplicateAudioBuffer()}','getAudioBuffer(){return this._audioBuffer}'),
 ('this._source.start(this.startTime,this.offset);this.isStarted=true','this._source.loop=this.getSample().loopMode==="forward";this._source.start(this.startTime,this.offset);this.isStarted=true'),
 ('this._source.start(this.startTime,this.offset+pauseTime);','this._source.loop=this.getSample().loopMode==="forward";this._syncPlaybackRate();this._source.start(this.startTime,this.offset+pauseTime);'),
 ('this._source.connect(this.getPositionWorklet());',''),
 ('this.getOutputNode().connect(GodotAudio.ctx.destination);return','const lim=GodotAudio.ctx.createDynamicsCompressor();lim.threshold.value=-3;lim.knee.value=0;lim.ratio.value=20;lim.attack.value=.002;lim.release.value=.1;const trim=GodotAudio.ctx.createGain();trim.gain.value=.8;this.getOutputNode().connect(lim).connect(trim).connect(GodotAudio.ctx.destination);return'),
]:
    assert s.count(a)==1,('engine script changed',a,s.count(a)); s=s.replace(a,b)
open(f,'w').write(s)
