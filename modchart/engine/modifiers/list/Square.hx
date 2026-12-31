package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Square extends Modifier {
	var sqID:Int;
	var sqOffsetID:Int;
	var sqPeriodID:Int;

	public function new(pf) {
		super(pf);
		sqID = findID('square');
		sqOffsetID = findID('squareOffset');
		sqPeriodID = findID('squarePeriod');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final squarep = getUnsafe(sqID, player);

		if (squarep == 0)
			return curPos;

		final offset = getUnsafe(sqOffsetID, player);
		final period = getUnsafe(sqPeriodID, player);
		final amp = (Math.PI * (params.distance + offset) / (ARROW_SIZE + (period * ARROW_SIZE)));

		curPos.x += squarep * square(amp);

		return curPos;
	}

	inline function square(angle:Float):Float {
		final fAngle = angle % (Math.PI * 2);
		return fAngle >= Math.PI ? -1.0 : 1.0;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(sqID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
