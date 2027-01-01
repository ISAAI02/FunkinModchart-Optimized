package modchart.engine.modifiers.list;

import haxe.ds.Vector;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Attenuate extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var baseID:Int;
	var xID:Int;
	var yID:Int;
	var zID:Int;
	var scaleID:Int;

	var _prepPlayer:Int = -1;
	var _x:Float = 0;
	var _y:Float = 0;
	var _z:Float = 0;
	var _invScale:Float = 0.004;
	var _recX:Vector<Float>;
	var _recY:Vector<Float>;

	public function new(pf) {
		super(pf);

		baseID = findID('attenuate');
		xID = findID('attenuatex');
		yID = findID('attenuatey');
		zID = findID('attenuatez');
		scaleID = findID('attenuatescale');
		_recX = new Vector<Float>(MAX_CACHED_LANES);
		_recY = new Vector<Float>(MAX_CACHED_LANES);
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int):Void {
		final base = getUnsafe(baseID, player);
		_x = base + getUnsafe(xID, player);
		_y = base + getUnsafe(yID, player);
		_z = getUnsafe(zID, player);
		if (_x == 0 && _y == 0 && _z == 0)
			return;
		var sc = getUnsafe(scaleID, player);
		if (sc <= 0) sc = 250.0;
		_invScale = 1.0 / sc;

		final half = ARROW_SIZEDIV2;
		final kc = getKeyCount(player);
		final n = kc < MAX_CACHED_LANES ? kc : MAX_CACHED_LANES;
		for (l in 0...n) {
			_recX[l] = getReceptorX(l, player) + half;
			_recY[l] = getReceptorY(l, player) + half;
		}
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		computeParams(player);
	}

	override public function isEnabled(player:Int):Bool {
		final b = getUnsafe(baseID, player);
		return (b + getUnsafe(xID, player)) != 0 || (b + getUnsafe(yID, player)) != 0 || getUnsafe(zID, player) != 0;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		if (!(@:privateAccess pf.modifiers._frameActive && _prepPlayer == player))
			computeParams(player);

		if (_x == 0 && _y == 0 && _z == 0)
			return curPos;

		final absD = params.distance >= 0 ? params.distance : -params.distance;
		final att = (1.0 / (1.0 + absD * _invScale)) - 1.0;

		final lane = params.lane;
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;
		final baseX = inCache ? _recX[lane] : (getReceptorX(lane, player) + ARROW_SIZEDIV2);
		final baseY = inCache ? _recY[lane] : (getReceptorY(lane, player) + ARROW_SIZEDIV2);

		if (_x != 0)
			curPos.x += (curPos.x - baseX) * att * _x;
		if (_y != 0)
			curPos.y += (curPos.y - baseY) * att * _y;
		if (_z != 0)
			curPos.z += curPos.z * att * _z;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
