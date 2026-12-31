package modchart.engine.modifiers.list;

import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private final class BumpyAxisIDs {
	public var valID:Int;
	public var offsetID:Int;
	public var periodID:Int;
	public var multID:Int;
	public var laneValIDs:Vector<Int>;
	public var laneOffsetIDs:Vector<Int>;
	public var lanePeriodIDs:Vector<Int>;
	public var laneMultIDs:Vector<Int>;

	public function new(mod:Bumpy, prefix:String, axis:String, maxLanes:Int) {
		valID = mod.findID('bumpy$prefix$axis');
		offsetID = mod.findID('bumpy$prefix${axis}Offset');
		periodID = mod.findID('bumpy$prefix${axis}Period');
		multID = mod.findID('bumpy$prefix${axis}Mult');
		laneValIDs = new Vector<Int>(maxLanes);
		laneOffsetIDs = new Vector<Int>(maxLanes);
		lanePeriodIDs = new Vector<Int>(maxLanes);
		laneMultIDs = new Vector<Int>(maxLanes);
		for (l in 0...maxLanes) {
			laneValIDs[l] = mod.findID('bumpy$prefix$axis$l');
			laneOffsetIDs[l] = mod.findID('bumpy$prefix$axis${l}Offset');
			lanePeriodIDs[l] = mod.findID('bumpy$prefix$axis${l}Period');
			laneMultIDs[l] = mod.findID('bumpy$prefix$axis${l}Mult');
		}
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Bumpy extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var posBase:BumpyAxisIDs;
	var posX:BumpyAxisIDs;
	var posY:BumpyAxisIDs;
	var posZ:BumpyAxisIDs;

	var angBase:BumpyAxisIDs;
	var angX:BumpyAxisIDs;
	var angY:BumpyAxisIDs;
	var angZ:BumpyAxisIDs;

	public function new(pf) {
		super(pf);

		var stuff = ['', 'Angle'];
		for (i in 0...stuff.length) {
			setPercent('bumpy' + stuff[i] + 'Mult', 1, -1);
			setPercent('bumpy' + stuff[i] + 'XMult', 1, -1);
			setPercent('bumpy' + stuff[i] + 'YMult', 1, -1);
			setPercent('bumpy' + stuff[i] + 'ZMult', 1, -1);
		}

		posBase = new BumpyAxisIDs(this, '', '', MAX_CACHED_LANES);
		posX = new BumpyAxisIDs(this, '', 'x', MAX_CACHED_LANES);
		posY = new BumpyAxisIDs(this, '', 'y', MAX_CACHED_LANES);
		posZ = new BumpyAxisIDs(this, '', 'z', MAX_CACHED_LANES);

		angBase = new BumpyAxisIDs(this, 'Angle', '', MAX_CACHED_LANES);
		angX = new BumpyAxisIDs(this, 'Angle', 'x', MAX_CACHED_LANES);
		angY = new BumpyAxisIDs(this, 'Angle', 'y', MAX_CACHED_LANES);
		angZ = new BumpyAxisIDs(this, 'Angle', 'z', MAX_CACHED_LANES);
		_fmSkipShouldRun = true;
	}

	inline function hasAxis(ids:BumpyAxisIDs, player:Int):Bool {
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
		return hasAxis(posBase, player) || hasAxis(posX, player) || hasAxis(posY, player) || hasAxis(posZ, player)
			|| hasAxis(angBase, player) || hasAxis(angX, player) || hasAxis(angY, player) || hasAxis(angZ, player);
	}

	static final M_24 = 1 / 24;

	inline function computeShift(ids:BumpyAxisIDs, params:ModifierParameters, player:Int, lane:Int):Float {
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;
		final amount = getUnsafe(ids.valID, player) + (inCache ? getUnsafe(ids.laneValIDs[lane], player) : 0);
		if (amount == 0)
			return 0;

		final offset = getUnsafe(ids.offsetID, player) + (inCache ? getUnsafe(ids.laneOffsetIDs[lane], player) : 0);
		final period = getUnsafe(ids.periodID, player) + (inCache ? getUnsafe(ids.lanePeriodIDs[lane], player) : 0);
		final mult = getUnsafe(ids.multID, player) + (inCache ? getUnsafe(ids.laneMultIDs[lane], player) : 0);
		final scrollSpeed = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameScrollSpeed : getScrollSpeed();
		final keyCount = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameKeyCount : getKeyCount();

		final bumpyMath = 40 * sin(((params.distance * 0.01) + (100.0 * offset) / ((period * (mult * 24.0)) +
			24.0)) / ((scrollSpeed * mult) / 2)) * (keyCount / 2.0);
		return amount * bumpyMath;
	}

	public function applyAngle(vis:VisualParameters, params:ModifierParameters, axis:String, realAxis:String) {
		final ids = switch (axis) {
			case 'x': angX;
			case 'y': angY;
			case 'z': angZ;
			default: angBase;
		};
		final shift = computeShift(ids, params, params.player, params.lane);
		if (shift == 0)
			return;
		switch (realAxis) {
			case 'x':
				vis.angleX += shift;
			case 'y':
				vis.angleY += shift;
			case 'z':
				vis.angleZ += shift;
		}
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;

		curPos.z += computeShift(posBase, params, player, lane);
		curPos.x += computeShift(posX, params, player, lane);
		curPos.y += computeShift(posY, params, player, lane);
		curPos.z += computeShift(posZ, params, player, lane);

		return curPos;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;

		data.angleZ += computeShift(angBase, params, player, lane);
		data.angleX += computeShift(angX, params, player, lane);
		data.angleY += computeShift(angY, params, player, lane);
		data.angleZ += computeShift(angZ, params, player, lane);

		return data;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
