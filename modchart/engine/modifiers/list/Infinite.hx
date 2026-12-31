package modchart.engine.modifiers.list;

import flixel.math.FlxMath;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Infinite extends Modifier {
	var infID:Int;

	public function new(pf) {
		super(pf);
		infID = findID('infinite');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override function render(pos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(infID, params.player);

		if (perc == 0)
			return pos;

		final rat = params.lane % 2 == 0 ? 1 : -1;
		final fTime = (-params.distance * Math.PI * 0.001) + rat * (Math.PI * 0.5);
		final fTime2 = fTime * 2;
		final invTransf = 2 / (3 - cos(fTime2));

		final tx = WIDTH * .5 + invTransf * cos(fTime) * 580;
		final ty = HEIGHT * .5 + invTransf * (sin(fTime2) * .5) * 750;

		pos.x += (tx - pos.x) * perc;
		pos.y += (ty - pos.y) * perc;
		pos.z += (0 - pos.z) * perc;
		return pos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(infID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
