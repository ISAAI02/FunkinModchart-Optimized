package modchart.engine.modifiers.list.false_paradise;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class CounterClockWise extends Modifier {
	var ccwID:Int;

	public function new(pf) {
		super(pf);
		ccwID = findID('counterClockWise');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(ccwID, params.player);
		if (perc == 0)
			return curPos;

		final strumTime = params.songTime + params.distance;
		final centerX = WIDTH * .5;
		final centerY = HEIGHT * .5;
		final radiusOffset = ARROW_SIZE * (params.lane - 1.5);
		final crochet = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameCrochet : Adapter.instance.getCurrentCrochet();
		final angle = strumTime / crochet * 0.25 * Math.PI;

		final radius = 200 + radiusOffset * cos(angle * 0.0625);
		final outX = centerX + cos(angle) * radius;
		final outY = centerY + sin(angle) * radius;

		curPos.x += (outX - curPos.x) * perc;
		curPos.y += (outY - curPos.y) * perc;
		curPos.z += (0 - curPos.z) * perc;
		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(ccwID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return getUnsafe(ccwID, params.player) != 0;
}
