package modchart.engine.modifiers.list;

import flixel.FlxG;
import flixel.math.FlxMath;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ReceptorScroll extends Modifier {
	var recScrollID:Int;

	public function new(pf) {
		super(pf);
		recScrollID = findID('receptorScroll');
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(recScrollID, params.player);

		if (perc == 0)
			return curPos;

		final moveSpeed = (@:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameCrochet : Adapter.instance.getCurrentCrochet()) * 4;
		final diff = -params.distance;
		final songTime = params.songTime;
		final vDiff = -(diff - songTime) / moveSpeed;
		final reversed = Math.floor(vDiff) % 2 == 0;

		final startY = curPos.y;
		final revPerc = reversed ? 1 - vDiff % 1 : vDiff % 1;
		final upscrollOffset = 50;
		final downscrollOffset = HEIGHT - 150;

		final endY = upscrollOffset + ((downscrollOffset - ARROW_SIZEDIV2) * revPerc) + ARROW_SIZEDIV2;

		curPos.y = FlxMath.lerp(startY, endY, perc);
		return curPos;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters):VisualParameters {
		final perc = getUnsafe(recScrollID, params.player);
		if (perc == 0)
			return data;

		final moveSpeed = (@:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameCrochet : Adapter.instance.getCurrentCrochet()) * 4;
		final songTime = params.songTime;
		final currentCycle = Math.floor(songTime / moveSpeed) % 2;
		final noteTime = songTime + params.distance;
		final noteCycle = Math.floor(noteTime / moveSpeed) % 2;

		data.alpha = (currentCycle == noteCycle) ? 1.0 : 0.3;

		return data;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(recScrollID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
