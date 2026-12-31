package modchart.engine.modifiers.list;

import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private final class BeatAxisIDs {
	public var valID:Int;
	public var speedID:Int;
	public var offsetID:Int;
	public var multID:Int;
	public var laneValIDs:Vector<Int>;

	public function new(mod:Beat, axis:String, maxLanes:Int) {
		valID = mod.findID('beat$axis');
		speedID = mod.findID('beat${axis}Speed');
		offsetID = mod.findID('beat${axis}Offset');
		multID = mod.findID('beat${axis}Mult');
		laneValIDs = new Vector<Int>(maxLanes);
		for (l in 0...maxLanes)
			laneValIDs[l] = mod.findID('beat$axis$l');
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Beat extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var axisBase:BeatAxisIDs;
	var axisX:BeatAxisIDs;
	var axisY:BeatAxisIDs;
	var axisZ:BeatAxisIDs;

	public function new(pf) {
		super(pf);

		for (x in ['x', 'y', 'z', ''])
			setPercent('beat${x}Speed', 1);

		axisBase = new BeatAxisIDs(this, '', MAX_CACHED_LANES);
		axisX = new BeatAxisIDs(this, 'x', MAX_CACHED_LANES);
		axisY = new BeatAxisIDs(this, 'y', MAX_CACHED_LANES);
		axisZ = new BeatAxisIDs(this, 'z', MAX_CACHED_LANES);
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	inline function hasAxis(ids:BeatAxisIDs, player:Int):Bool {
		var active = getUnsafe(ids.valID, player) != 0;
		if (!active) {
			final lanes = ids.laneValIDs;
			for (l in 0...MAX_CACHED_LANES) {
				if (getUnsafe(lanes[l], player) != 0) {
					active = true;
					break;
				}
			}
		}
		return active;
	}

	override public function isEnabled(player:Int):Bool {
		return hasAxis(axisBase, player) || hasAxis(axisX, player) || hasAxis(axisY, player) || hasAxis(axisZ, player);
	}

	static final fAccelTime:Float = 0.2;
	static final fTotalTime:Float = 0.5;

	static final zeroOneFactor = 1 / fAccelTime;
	static final oneZeroFactor = 1 / fTotalTime;

	@:dox(hide)
	@:noCompletion private inline function beatMath(params:ModifierParameters, offset:Float, mult:Float, speed:Float):Float {
		var fBeat = ((params.curBeat * speed) + offset) + fAccelTime;

		if (fBeat <= 0)
			return 0;

		final bEvenBeat = Std.int(fBeat) % 2 != 0;
		fBeat = (fBeat % 1 + 1) % 1;

		if (fBeat >= fTotalTime)
			return 0;
		var fAmount:Float;

		if (fBeat < fAccelTime) {
			final t = fBeat * zeroOneFactor;
			fAmount = t * t;
		} else {
			final fcBeat = fBeat * oneZeroFactor;
			fAmount = (1 - fcBeat) * (1 + fcBeat);
		}

		if (bEvenBeat)
			fAmount *= -1;

		return 20 * fAmount * cos(params.distance * 0.01 * mult);
	}

	@:dox(hide)
	@:noCompletion private inline function computeBeat(ids:BeatAxisIDs, params:ModifierParameters, player:Int, lane:Int):Float {
		final laneVal = (lane >= 0 && lane < MAX_CACHED_LANES) ? getUnsafe(ids.laneValIDs[lane], player) : 0;
		final amount = getUnsafe(ids.valID, player) + laneVal;
		if (laneVal == 0 && amount == 0)
			return 0;

		final speed = getUnsafe(ids.speedID, player);
		final offset = getUnsafe(ids.offsetID, player);
		final mult = getUnsafe(ids.multID, player);
		return beatMath(params, offset, 1 + mult, speed) * amount;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;

		curPos.x += computeBeat(axisBase, params, player, lane);
		curPos.x += computeBeat(axisX, params, player, lane);
		curPos.y += computeBeat(axisY, params, player, lane);
		curPos.z += computeBeat(axisZ, params, player, lane);

		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
