package modchart.engine.modifiers.list.false_paradise;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Spiral extends Modifier {
	var spiralID:Int;
	var spiralDistID:Int;

	public function new(pf) {
		super(pf);
		spiralID = findID('spiral');
		spiralDistID = findID('spiralDist');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final perc = getUnsafe(spiralID, player);
		if (perc == 0)
			return curPos;

		final PI = Math.PI;
		final centerX = WIDTH * .5;
		final centerY = HEIGHT * .5;
		final radiusOffset = -params.distance * .25;
		final crochet = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameCrochet : Adapter.instance.getCurrentCrochet();
		final radius = radiusOffset + getUnsafe(spiralDistID, player) * params.lane;
		final baseAngle = -params.distance / crochet * PI;
		final beatAngle = params.curBeat * (PI * .25);
		final outX = centerX + cos(baseAngle + beatAngle) * radius;
		final outY = centerY + sin(baseAngle - beatAngle) * radius;
		final outZ = radius / (centerY * 4) - 1;

		curPos.x += (outX - curPos.x) * perc;
		curPos.y += (outY - curPos.y) * perc;
		curPos.z += (outZ - curPos.z) * perc;
		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(spiralID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return getUnsafe(spiralID, params.player) != 0;
}
