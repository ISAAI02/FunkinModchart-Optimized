package modchart.engine.modifiers.list;

import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class RandomSpeed extends Modifier {
	var amtID:Int;
	var minID:Int;
	var maxID:Int;
	var seedID:Int;

	var _prepPlayer:Int = -1;
	var _amt:Float = 0;
	var _min:Float = 0.5;
	var _range:Float = 1.0;
	var _seed:Int = 0;

	public function new(pf) {
		super(pf);

		amtID = findID('randomspeed');
		minID = findID('randomspeedmin');
		maxID = findID('randomspeedmax');
		seedID = findID('randomspeedseed');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int):Void {
		_amt = getUnsafe(amtID, player);
		if (_amt == 0)
			return;
		var mn = getUnsafe(minID, player);
		var mx = getUnsafe(maxID, player);
		if (mn == 0 && mx == 0) {
			mn = 0.5;
			mx = 1.5;
		} else if (mx < mn) {
			mx = mn;
		}
		_min = mn;
		_range = mx - mn;
		_seed = Std.int(getUnsafe(seedID, player));
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		computeParams(player);
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(amtID, player) != 0;

	// Fast deterministic integer hash (consistent per note across frames, zero Math.random jitter)
	inline function noteHash01(hitTimeMs:Float, lane:Int, seed:Int):Float {
		var h:Int = Std.int(hitTimeMs * 0.5) * 374761393 + lane * 668265263 + seed * 1442695041;
		h = (h ^ (h >>> 13)) * 1274126177;
		h = h ^ (h >>> 16);
		return (h & 0x7FFFFFFF) * (1.0 / 2147483647.0);
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		if (!(@:privateAccess pf.modifiers._frameActive && _prepPlayer == player))
			computeParams(player);

		if (_amt == 0)
			return curPos;

		final speedMult = _min + noteHash01(params.hitTime, params.lane, _seed) * _range;
		curPos.y += params.distance * (speedMult - 1.0) * _amt;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
