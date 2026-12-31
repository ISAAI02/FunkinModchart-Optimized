package modchart.engine.modifiers.list;

import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Skew extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var xID = 0;
	var yID = 0;
	var xLaneIDs:Vector<Int>;
	var yLaneIDs:Vector<Int>;

	public function new(pf) {
		super(pf);

		xID = findID('skewX');
		yID = findID('skewY');
		xLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		yLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		for (l in 0...MAX_CACHED_LANES) {
			xLaneIDs[l] = findID('skewX$l');
			yLaneIDs[l] = findID('skewY$l');
		}
		_fmHasPos = false;
		_fmSkipShouldRun = true;
	}

	override public function isEnabled(player:Int):Bool {
		if (getUnsafe(xID, player) != 0 || getUnsafe(yID, player) != 0)
			return true;
		for (l in 0...MAX_CACHED_LANES) {
			if (getUnsafe(xLaneIDs[l], player) != 0 || getUnsafe(yLaneIDs[l], player) != 0)
				return true;
		}
		return false;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters):VisualParameters {
		final lane = params.lane;
		final player = params.player;
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;

		data.skewX += getUnsafe(xID, player) + (inCache ? getUnsafe(xLaneIDs[lane], player) : getPercent('skewX' + Std.string(lane), player));
		data.skewY += getUnsafe(yID, player) + (inCache ? getUnsafe(yLaneIDs[lane], player) : getPercent('skewY' + Std.string(lane), player));

		return data;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
