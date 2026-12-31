package modchart.engine.modifiers.list.false_paradise;

import flixel.math.FlxMath;
import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private class TimeVector extends Vector3D {
	public var startDist = 0.0;
	public var endDist = 0.0;
	public var segLen = 0.0;
	public var next:TimeVector;
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class EyeShape extends Modifier {
	var eyeID:Int;
	var _path:Vector<TimeVector>;
	var _pathDistance:Float = 0;
	var _samplePos:Vector3 = new Vector3();

	static inline final SCALE:Float = 600;

	public function new(pf) {
		super(pf);
		eyeID = findID('eyeShape');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	function getDistancesOf(path:Vector<TimeVector>):Float {
		if (path.length == 0)
			return 0;
		var last = path[0];
		last.startDist = 0;
		var dist:Float = 0;

		for (index in 0...path.length) {
			final current = path[index];
			final dx = current.x - last.x;
			final dy = current.y - last.y;
			final dz = current.z - last.z;
			final len = Math.sqrt(dx * dx + dy * dy + dz * dz);

			current.startDist = (dist += len);
			last.next = current;
			last.endDist = current.startDist;
			last.segLen = len;
			last = current;
		}
		return dist;
	}

	function writePositionAt(distance:Float, out:Vector3):Vector3 {
		final lastSeg = _path.length - 2;
		if (lastSeg >= 0) {
			var lo = 0;
			var hi = lastSeg;
			while (lo <= hi) {
				final mid = (lo + hi) >> 1;
				final vec = _path[mid];
				if (distance < vec.startDist) {
					hi = mid - 1;
				} else if (distance > vec.endDist) {
					lo = mid + 1;
				} else if (vec.next != null) {
					final ratio = vec.segLen > 0 ? ((distance - vec.startDist) / vec.segLen) : 0;
					final nxt = vec.next;
					out.setTo(
						vec.x + (nxt.x - vec.x) * ratio,
						vec.y + (nxt.y - vec.y) * ratio,
						vec.z + (nxt.z - vec.z) * ratio
					);
					return out;
				} else {
					break;
				}
			}
		}
		final first = _path[0];
		out.setTo(first.x, first.y, first.z);
		return out;
	}

	function loadPath():Vector<TimeVector> {
		var pathArray:Array<TimeVector> = [];

		for (node in ModchartUtil.coolTextFile('modchart/eyeShape.csv')) {
			final coords = node.split(';');
			pathArray.push(new TimeVector(Std.parseFloat(coords[0]) * SCALE, Std.parseFloat(coords[1]) * SCALE, Std.parseFloat(coords[2]) * SCALE,
				Std.parseFloat(coords[3]) * SCALE));
		}

		final pathIterable = Vector.fromArrayCopy(pathArray);
		pathArray.resize(0);

		_pathDistance = getDistancesOf(pathIterable);
		return pathIterable;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(eyeID, params.player);

		if (perc == 0)
			return curPos;

		if (_path == null)
			_path = loadPath();
		if (_path.length == 0)
			return curPos;

		writePositionAt(params.distance / 2000.0 * _pathDistance, _samplePos);

		final tx = _samplePos.x + (WIDTH * .5 - 264 - 272);
		final ty = _samplePos.y + (HEIGHT * .5 + 280 - 260);
		final tz = _samplePos.z;

		curPos.x += (tx - curPos.x) * perc;
		curPos.y += (ty - curPos.y) * perc;
		curPos.z += (tz - curPos.z) * perc;
		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(eyeID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
