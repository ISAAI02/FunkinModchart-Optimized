package modchart.engine.modifiers.list;

import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Asymptote extends Modifier {
	var baseID:Int;
	var xID:Int;
	var yID:Int;
	var zID:Int;
	var scaleID:Int;
	var offsetID:Int;
	var sizeID:Int;

	var _prepPlayer:Int = -1;
	var _x:Float = 0;
	var _y:Float = 0;
	var _z:Float = 0;
	var _scale:Float = 1;
	var _offset:Float = 0;
	var _size:Float = 100;

	public function new(pf) {
		super(pf);

		baseID = findID('asymptote');
		xID = findID('asymptotex');
		yID = findID('asymptotey');
		zID = findID('asymptotez');
		scaleID = findID('asymptotescale');
		offsetID = findID('asymptoteoffset');
		sizeID = findID('asymptotesize');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int):Void {
		final base = getUnsafe(baseID, player);
		_x = base + getUnsafe(xID, player);
		_y = getUnsafe(yID, player);
		_z = getUnsafe(zID, player);
		if (_x == 0 && _y == 0 && _z == 0)
			return;
		var sc = getUnsafe(scaleID, player);
		if (sc == 0) sc = 1.0;
		var sz = getUnsafe(sizeID, player);
		if (sz <= 0) sz = 100.0;
		_scale = sc * ARROW_SIZE;
		_offset = getUnsafe(offsetID, player);
		_size = sz;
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

		if (_x == 0 && _y == 0 && _z == 0)
			return curPos;

		final d = params.distance + _offset;
		final absD = d >= 0 ? d : -d;
		// Safe bounded asymptote (never emits Infinity/NaN on Xbox)
		final curve = (d * _scale) / (absD + _size);
		curPos.x += curve * _x;
		curPos.y += curve * _y;
		curPos.z += curve * _z;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
