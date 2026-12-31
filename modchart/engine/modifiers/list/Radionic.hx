package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;
import modchart.backend.util.ModchartUtil;

// Circular motion based on the lane.
// Naming this `Radionic` since it seems like a Radionic Graphic.
// Inspired by `The Poenix NotITG Modchart` at 0:35
// Warning!: This should be AFTER regular modifiers (drunk, beat, transform, etc) and BEFORE rotation modifiers.
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Radionic extends Modifier {
	var radID:Int;
	var _reverseMod:Modifier;
	var _tmpRevPos:Vector3 = new Vector3();

	public function new(pf) {
		super(pf);
		radID = findID('radionic');
		_fmSkipShouldRun = true;
	}

	override public function render(pos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(radID, params.player);

		if (perc == 0)
			return pos;

		if (_reverseMod == null)
			_reverseMod = pf.modifiers.modifiers.get('reverse');

		final crochet = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameCrochet : Adapter.instance.getCurrentCrochet();
		final angle = ((1 / crochet) * ((params.songTime + params.distance) * Math.PI * .25) + (Math.PI * params.player));
		final offsetX = pos.x - getReceptorX(params.lane, params.player);
		var offsetY = 0.0;
		if (_reverseMod != null) {
			_tmpRevPos.copyFrom(pos);
			offsetY = pos.y - _reverseMod.render(_tmpRevPos, params).y;
		}

		final circf = ARROW_SIZE + params.lane * ARROW_SIZE;
		final sinAng = sin(angle);
		final cosAng = cos(angle);

		final tx = WIDTH * 0.5 + ((sinAng * offsetY + cosAng * (circf + offsetX)) * 0.7) * 1.125;
		final ty = HEIGHT * 0.5 + ((cosAng * offsetY + sinAng * (circf + offsetX)) * 0.7) * 0.875;

		pos.x += (tx - pos.x) * perc;
		pos.y += (ty - pos.y) * perc;
		return pos;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters):VisualParameters {
		final perc = getUnsafe(radID, params.player);

		if (perc == 0)
			return data;

		final amount = 0.6;
		final eased = FlxEase.cubeOut(params.curBeat - Math.floor(params.curBeat)) * amount;

		data.scaleX = perc * (data.scaleY = 1 + amount - eased);
		data.glow = perc * (-(amount - eased) * 2);

		return data;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(radID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
