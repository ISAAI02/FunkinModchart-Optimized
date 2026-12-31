package modchart.engine.modifiers.list;

import flixel.FlxG;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

class LocalRotate extends Rotate {
	override public function writeOrigin(curPos:Vector3, params:ModifierParameters, out:Vector3):Vector3 {
		final fixedLane = Math.round(getKeyCount(params.player) * .5);
		out.setTo(getReceptorX(fixedLane, params.player), getReceptorY(fixedLane, params.player), 0);
		return out;
	}

	override public function getRotateName():String
		return 'localRotate';

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
