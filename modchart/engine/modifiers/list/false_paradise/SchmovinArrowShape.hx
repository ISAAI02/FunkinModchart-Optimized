package modchart.engine.modifiers.list.false_paradise;

import flixel.math.FlxMath;
import haxe.ds.Vector;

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
class SchmovinArrowShape extends Modifier {
	var shapeID:Int;
	var shapeOffsetID:Int;
	var _path:Vector<TimeVector>;
	var _pathDistance:Float = 0;
	var _samplePos:Vector3 = new Vector3();

	static inline var SCALE:Float = 200;

	public function new(pf) {
		super(pf);
		shapeID = findID('schmovinArrowShape');
		shapeOffsetID = findID('schmovinArrowShapeOffset');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	function CalculatePathDistances(path:Vector<TimeVector>):Float {
		if (path.length == 0)
			return 0;
		var last = path[0];
		last.startDist = 0;
		var dist = 0.0;
		for (i in 1...path.length) {
			final current = path[i];
			final dx = current.x - last.x;
			final dy = current.y - last.y;
			final dz = current.z - last.z;
			final len = Math.sqrt(dx * dx + dy * dy + dz * dz);
			dist += len;
			current.startDist = dist;
			last.next = current;
			last.endDist = current.startDist;
			last.segLen = len;
			last = current;
		}
		return dist;
	}

	function writePointAlongPath(distance:Float, out:Vector3):Vector3 {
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

	function LoadPath():Vector<TimeVector> {
		final file = ModchartUtil.coolTextFile('modchart/arrowShape.csv');
		var pathArr:Array<TimeVector> = [];
		for (line in file) {
			final coords = line.split(';');
			final vec = new TimeVector(Std.parseFloat(coords[0]), Std.parseFloat(coords[1]), Std.parseFloat(coords[2]), Std.parseFloat(coords[3]));
			vec.scaleBy(SCALE);
			pathArr.push(vec);
		}
		final vecPath = Vector.fromArrayCopy(pathArr);
		pathArr.resize(0);
		_pathDistance = CalculatePathDistances(vecPath);
		return vecPath;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(shapeID, params.player);

		if (perc == 0)
			return curPos;

		if (_path == null)
			_path = LoadPath();
		if (_path.length == 0)
			return curPos;

		writePointAlongPath(params.distance / 1500.0 * _pathDistance, _samplePos);

		final tx = _samplePos.x + WIDTH * .5;
		final ty = _samplePos.y + HEIGHT * .5 + 280;
		final tz = _samplePos.z + params.lane * getUnsafe(shapeOffsetID, params.player) + curPos.z;

		curPos.x += (tx - curPos.x) * perc;
		curPos.y += (ty - curPos.y) * perc;
		curPos.z += (tz - curPos.z) * perc;
		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(shapeID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
