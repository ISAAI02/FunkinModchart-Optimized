package modchart.engine.modifiers.list;

import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;

private final class ConfusionAxisIDs {
	public var confID:Int;
	public var offID:Int;
	public var spinID:Int;
	public var spinSpeedID:Int;
	public var confLaneIDs:Vector<Int>;
	public var offLaneIDs:Vector<Int>;

	public function new(mod:Confusion, axis:String, spinName:String, maxLanes:Int) {
		confID = mod.findID('confusion$axis');
		offID = mod.findID('confusionOffset$axis');
		spinID = mod.findID(spinName);
		spinSpeedID = mod.findID('${spinName}Speed');
		confLaneIDs = new Vector<Int>(maxLanes);
		offLaneIDs = new Vector<Int>(maxLanes);
		for (l in 0...maxLanes) {
			confLaneIDs[l] = mod.findID('confusion$axis$l');
			offLaneIDs[l] = mod.findID('confusionOffset$axis$l');
		}
	}
}

class Confusion extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var axisBase:ConfusionAxisIDs;
	var axisX:ConfusionAxisIDs;
	var axisY:ConfusionAxisIDs;
	var axisZ:ConfusionAxisIDs;

	public function new(pf) {
		super(pf);

		axisBase = new ConfusionAxisIDs(this, '', 'dizzy', MAX_CACHED_LANES);
		axisX = new ConfusionAxisIDs(this, 'x', 'roll', MAX_CACHED_LANES);
		axisY = new ConfusionAxisIDs(this, 'y', 'twirl', MAX_CACHED_LANES);
		axisZ = new ConfusionAxisIDs(this, 'z', 'dizzy', MAX_CACHED_LANES);
	}

	inline function computeAngle(ids:ConfusionAxisIDs, params:ModifierParameters, player:Int, lane:Int):Float {
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;
		var angle = 0.;

		final conf = getUnsafe(ids.confID, player) + (inCache ? getUnsafe(ids.confLaneIDs[lane], player) : 0);
		if (conf != 0)
			angle -= (params.curBeat * conf) % 360;

		final off = getUnsafe(ids.offID, player) + (inCache ? getUnsafe(ids.offLaneIDs[lane], player) : 0);
		angle += off;

		final spin = getUnsafe(ids.spinID, player);
		if (spin != 0)
			angle += spin * (params.distance * 0.1 * (1 + getUnsafe(ids.spinSpeedID, player)));

		return angle;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;

		data.angleZ += computeAngle(axisBase, params, player, lane);
		data.angleX += computeAngle(axisX, params, player, lane);
		data.angleY += computeAngle(axisY, params, player, lane);
		data.angleZ += computeAngle(axisZ, params, player, lane);

		return data;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
