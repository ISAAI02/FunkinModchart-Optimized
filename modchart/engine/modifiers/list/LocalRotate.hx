package modchart.engine.modifiers.list;

import flixel.FlxG;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class LocalRotate extends Rotate {
	override public function writeOrigin(curPos:Vector3, params:ModifierParameters, out:Vector3):Vector3 {
		final kCount = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameKeyCount : getKeyCount(params.player);
		final fixedLane = Math.round(kCount * .5);
		out.setTo(getReceptorX(fixedLane, params.player), getReceptorY(fixedLane, params.player), 0);
		return out;
	}

	override public function getRotateName():String
		return 'localRotate';

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
