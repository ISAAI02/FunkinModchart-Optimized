package modchart.engine.modifiers.list;

import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Transform extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var xID = 0;
	var yID = 0;
	var zID = 0;

	var xOID = 0;
	var yOID = 0;
	var zOID = 0;

	var xLaneIDs:Vector<Int>;
	var yLaneIDs:Vector<Int>;
	var zLaneIDs:Vector<Int>;

	public function new(pf) {
		super(pf);

		xID = findID('x');
		yID = findID('y');
		zID = findID('z');

		xOID = findID('xoffset');
		yOID = findID('yoffset');
		zOID = findID('zoffset');

		xLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		yLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		zLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		for (l in 0...MAX_CACHED_LANES) {
			xLaneIDs[l] = findID('x$l');
			yLaneIDs[l] = findID('y$l');
			zLaneIDs[l] = findID('z$l');
		}
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function isEnabled(player:Int):Bool {
		if (getUnsafe(xID, player) != 0 || getUnsafe(yID, player) != 0 || getUnsafe(zID, player) != 0
			|| getUnsafe(xOID, player) != 0 || getUnsafe(yOID, player) != 0 || getUnsafe(zOID, player) != 0)
			return true;
		for (l in 0...MAX_CACHED_LANES) {
			if (getUnsafe(xLaneIDs[l], player) != 0 || getUnsafe(yLaneIDs[l], player) != 0 || getUnsafe(zLaneIDs[l], player) != 0)
				return true;
		}
		return false;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final lane = params.lane;
		final player = params.player;
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;

		curPos.x += getUnsafe(xID, player) + getUnsafe(xOID, player) + (inCache ? getUnsafe(xLaneIDs[lane], player) : getPercent('x' + Std.string(lane), player));
		curPos.y += getUnsafe(yID, player) + getUnsafe(yOID, player) + (inCache ? getUnsafe(yLaneIDs[lane], player) : getPercent('y' + Std.string(lane), player));
		curPos.z += getUnsafe(zID, player) + getUnsafe(zOID, player) + (inCache ? getUnsafe(zLaneIDs[lane], player) : getPercent('z' + Std.string(lane), player));

		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
