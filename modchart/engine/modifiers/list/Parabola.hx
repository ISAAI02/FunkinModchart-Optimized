package modchart.engine.modifiers.list;

import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Parabola extends Modifier {
	var baseID:Int;
	var xID:Int;
	var yID:Int;
	var zID:Int;

	var _prepPlayer:Int = -1;
	var _xScale:Float = 0;
	var _yScale:Float = 0;
	var _zScale:Float = 0;
	var _invHeight:Float = 1 / 720;

	public function new(pf) {
		super(pf);

		baseID = findID('parabola');
		xID = findID('parabolax');
		yID = findID('parabolay');
		zID = findID('parabolaz');
		_invHeight = HEIGHT > 0 ? (1.0 / HEIGHT) : (1.0 / 720.0);
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int):Void {
		final scale = ARROW_SIZE * 2.0;
		_xScale = (getUnsafe(baseID, player) + getUnsafe(xID, player)) * scale;
		_yScale = getUnsafe(yID, player) * scale;
		_zScale = getUnsafe(zID, player) * scale;
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		computeParams(player);
	}

	override public function isEnabled(player:Int):Bool
		return (getUnsafe(baseID, player) + getUnsafe(xID, player)) != 0 || getUnsafe(yID, player) != 0 || getUnsafe(zID, player) != 0;

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		if (!(@:privateAccess pf.modifiers._frameActive && _prepPlayer == player))
			computeParams(player);

		if (_xScale == 0 && _yScale == 0 && _zScale == 0)
			return curPos;

		final u = params.distance * _invHeight;
		final u2 = u * u;
		curPos.x += u2 * _xScale;
		curPos.y += u2 * _yScale;
		curPos.z += u2 * _zScale;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
