package modchart.engine.modifiers.list;

import flixel.math.FlxMath;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Drugged extends Modifier {
	var drugID:Int;

	public function new(pf) {
		super(pf);
		drugID = findID('drugged');
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final drug = getUnsafe(drugID, params.player);
		if (drug == 0)
			return curPos;

		final x = (params.distance * 0.009) + (params.lane * 0.125);
		final t = 0.01 * (-params.songTime * 0.0025 * 130.0);
		var y = sin(x);
		y += sin(x * 2.1 + t) * 4.5;
		y += sin(x * 1.72 + t * 1.121) * 4.0;
		y += sin(x * 2.221 + t * 0.437) * 5.0;
		y += sin(x * 3.1122 + t * 4.269) * 2.5;
		y *= 0.06;

		curPos.x += y * drug * ARROW_SIZE * 0.8;

		return curPos;
	}

	override public function visuals(visuals:VisualParameters, params:ModifierParameters) {
		final drug = getUnsafe(drugID, params.player);
		if (drug == 0)
			return visuals;

		final x = (params.distance * 0.025) + (params.lane * 0.3);
		final t = 0.01 * (-params.songTime * 0.005 * 130.0);
		var y = sin(x);
		y += sin(x * 2.1 + t) * 4.5;
		y += sin(x * 1.72 + t * 1.121) * 4.0;
		y += sin(x * 2.221 + t * 0.437) * 5.0;
		y += sin(x * 3.1122 + t * 4.269) * 2.5;
		y *= 0.06;

		y = -FlxMath.bound(y, -1, 1);

		final squishX = 1 + FlxMath.bound(y, -1, 0) * -1 * 0.6;
		final squishY = 1 + FlxMath.bound(y, 0, 1) * 0.6;

		visuals.scaleX = FlxMath.lerp(visuals.scaleX, visuals.scaleX * squishX, drug);
		visuals.scaleY = FlxMath.lerp(visuals.scaleY, visuals.scaleY * squishY, drug);

		final preproduct = Math.asin(y);

		visuals.glow = FlxMath.lerp(visuals.glow, y * -.7, drug);
		visuals.glowR = FlxMath.lerp(visuals.glowR, visuals.glowR - (0.5 + sin(preproduct * 1.4) * .5), drug);
		visuals.glowG = FlxMath.lerp(visuals.glowG, visuals.glowG + (0.4 + cos(preproduct * 0.5) * .6), drug);
		visuals.glowB = FlxMath.lerp(visuals.glowB, visuals.glowB - (0.2 + tan(preproduct) * .8), drug);

		return visuals;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(drugID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
