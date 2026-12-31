package modchart.engine.modifiers.list;

import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private final class ScaleAxisIDs {
	public var scaleID:Int;
	public var tinyID:Int;
	public var scaleLaneIDs:Vector<Int>;
	public var tinyLaneIDs:Vector<Int>;

	public function new(mod:Scale, axis:String, maxLanes:Int) {
		scaleID = mod.findID('scale$axis');
		tinyID = mod.findID('tiny$axis');
		scaleLaneIDs = new Vector<Int>(maxLanes);
		tinyLaneIDs = new Vector<Int>(maxLanes);
		for (l in 0...maxLanes) {
			scaleLaneIDs[l] = mod.findID('scale$axis$l');
			tinyLaneIDs[l] = mod.findID('tiny$axis$l');
		}
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Scale extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var axisBase:ScaleAxisIDs;
	var axisX:ScaleAxisIDs;
	var axisY:ScaleAxisIDs;

	public function new(pf) {
		super(pf);

		setPercent('scale', 1, -1);
		setPercent('scaleX', 1, -1);
		setPercent('scaleY', 1, -1);

		axisBase = new ScaleAxisIDs(this, '', MAX_CACHED_LANES);
		axisX = new ScaleAxisIDs(this, 'x', MAX_CACHED_LANES);
		axisY = new ScaleAxisIDs(this, 'y', MAX_CACHED_LANES);
		_fmHasPos = false;
		_fmSkipShouldRun = true;
	}

	inline function hasAxis(ids:ScaleAxisIDs, player:Int):Bool {
		var active = getUnsafe(ids.scaleID, player) != 1 || getUnsafe(ids.tinyID, player) != 0;
		if (!active) {
			final sL = ids.scaleLaneIDs;
			final tL = ids.tinyLaneIDs;
			for (l in 0...MAX_CACHED_LANES) {
				if (getUnsafe(sL[l], player) != 0 || getUnsafe(tL[l], player) != 0) {
					active = true;
					break;
				}
			}
		}
		return active;
	}

	override public function isEnabled(player:Int):Bool {
		return hasAxis(axisBase, player) || hasAxis(axisX, player) || hasAxis(axisY, player);
	}

	inline function computeScale(ids:ScaleAxisIDs, player:Int, lane:Int):Float {
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;
		var scale = getUnsafe(ids.scaleID, player) + (inCache ? getUnsafe(ids.scaleLaneIDs[lane], player) : 0);
		final tiny = getUnsafe(ids.tinyID, player) + (inCache ? getUnsafe(ids.tinyLaneIDs[lane], player) : 0);
		if (tiny != 0)
			scale *= 1 - tiny * 0.5;
		return scale;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;

		final sBase = computeScale(axisBase, player, lane);
		if (sBase != 1) {
			data.scaleX *= sBase;
			data.scaleY *= sBase;
		}
		final sX = computeScale(axisX, player, lane);
		if (sX != 1)
			data.scaleX *= sX;
		final sY = computeScale(axisY, player, lane);
		if (sY != 1)
			data.scaleY *= sY;

		return data;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
