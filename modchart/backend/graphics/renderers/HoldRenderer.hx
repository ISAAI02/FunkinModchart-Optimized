package modchart.backend.graphics.renderers;

import haxe.ds.IntMap;

using flixel.util.FlxColorTransformUtil;

@:publicFields
@:structInit
private final class HoldSegmentBuf {
	var origin:Vector3 = new Vector3();
	var left:Vector3 = new Vector3();
	var right:Vector3 = new Vector3();
	var alpha:Float = 1;
	var glow:Float = 0;
	var glowR:Float = 1;
	var glowG:Float = 1;
	var glowB:Float = 1;
	var depth:Float = 0;
	var curZ:Float = 1;
	var zScale:Float = 1;
	var visAngleY:Float = 0;
	var visSkewX:Float = 0;
	var visSkewY:Float = 0;
	var visScaleX:Float = 1;
	var visScaleY:Float = 1;
	var clipped:Bool = false;
}

@:publicFields
@:structInit
private final class HoldUVCache {
	var left:Float = -99999;
	var right:Float = -99999;
	var top:Float = -99999;
	var bottom:Float = -99999;
	var angle:Float = -99999;
	var subs:Int = -1;
}

final __matrix:Matrix = new Matrix();
final __segPos:Vector3 = new Vector3();
final __segView:Vector3 = new Vector3();
final __segTail:Vector3 = new Vector3();
final __parentPos:Vector3 = new Vector3();
final __holdBasePos:Vector3 = new Vector3();
final _holdRotQ:Quaternion = new Quaternion(0, 0, 0, 1);
final __holdParentData:ArrowData = {
	hitTime: 0,
	distance: 0,
	lane: 0,
	player: 0,
	hitten: false,
	isTapArrow: true
};
final __holdParamsA:ArrowData = {
	hitTime: 0,
	distance: 0,
	lane: 0,
	player: 0,
	hitten: false,
	isTapArrow: true
};
final __holdParamsB:ArrowData = {
	hitTime: 0,
	distance: 0,
	lane: 0,
	player: 0,
	hitten: false,
	isTapArrow: true
};

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class HoldRenderer extends BaseRenderer<FlxSprite> {
	private var _indicesCache:IntMap<openfl.Vector<Int>> = new IntMap();
	private var _pool:Array<DrawCommand> = [];
	private var _gradColors:Array<NativeVector<ColorTransform>> = [];
	private var _flatColors:Array<ColorTransform> = [];
	private var _uvCache:Array<HoldUVCache> = [];
	private var _poolIndex:Int = 0;
	private var _lastSlot:Int = 0;

	private var _segA:HoldSegmentBuf = {};
	private var _segB:HoldSegmentBuf = {};
	private var _segScratch:HoldSegmentBuf = {};

	var _longID:Int;
	var _shortID:Int;
	var _c2ID:Int;
	var _dizzyID:Int;
	var _rotXID:Int;
	var _rotYID:Int;
	var _rotZID:Int;
	var _straightID:Int;

	public function new(parent:PlayField) {
		super(parent);

		parent.setPercent('dizzyHolds', 1, -1);
		@:privateAccess {
			_longID = parent.modifiers.__findID('longHolds');
			_shortID = parent.modifiers.__findID('shortHolds');
			_c2ID = parent.modifiers.__findID('centered2');
			_dizzyID = parent.modifiers.__findID('dizzyHolds');
			_rotXID = parent.modifiers.__findID('holdRotateX');
			_rotYID = parent.modifiers.__findID('holdRotateY');
			_rotZID = parent.modifiers.__findID('holdRotateZ');
			_straightID = parent.modifiers.__findID('straightHolds');
		}
	}

	override public function resetFrameCache():Void {
		__lastPlayer = -1;
		_poolIndex = 0;
	}

	inline function getIndices(subdivisionCount:Int):openfl.Vector<Int> {
		var cached = _indicesCache.get(subdivisionCount);
		if (cached != null)
			return cached;

		final idx = new openfl.Vector<Int>(subdivisionCount * 6, true);
		for (subdivision in 0...subdivisionCount) {
			final vertexPosition = subdivision * 4;
			final indexCount = subdivision * 6;

			idx[indexCount] = vertexPosition;
			idx[indexCount + 1] = vertexPosition + 1;
			idx[indexCount + 2] = vertexPosition + 3;
			idx[indexCount + 3] = vertexPosition;
			idx[indexCount + 4] = vertexPosition + 2;
			idx[indexCount + 5] = vertexPosition + 3;
		}
		_indicesCache.set(subdivisionCount, idx);
		return idx;
	}

	inline function acquireCmd(subdivisions:Int):DrawCommand {
		final slot = _poolIndex++;
		_lastSlot = slot;
		var dc:DrawCommand;
		if (slot < _pool.length) {
			dc = _pool[slot];
			var cols = _gradColors[slot];
			if (dc.vertices.length != 8 * subdivisions) {
				dc.vertices = new openfl.Vector<Float>(8 * subdivisions, true);
				dc.uvs = new openfl.Vector<Float>(12 * subdivisions, true);
				cols = new NativeVector<ColorTransform>(subdivisions);
				for (i in 0...subdivisions)
					cols[i] = new ColorTransform();
				_gradColors[slot] = cols;
				_uvCache[slot].subs = -1;
			}
			dc.colors = cols;
			dc.color = null;
			return dc;
		}
		final cols = new NativeVector<ColorTransform>(subdivisions);
		for (i in 0...subdivisions)
			cols[i] = new ColorTransform();
		dc = {
			parent: null,
			graphic: null,
			antialiasing: false,
			blend: null,
			shader: null,
			cameras: null,
			vertices: new openfl.Vector<Float>(8 * subdivisions, true),
			uvs: new openfl.Vector<Float>(12 * subdivisions, true),
			indices: null,
			color: null,
			colors: cols,
			isColored: false,
			hasColorOffsets: false
		};
		_pool.push(dc);
		_gradColors.push(cols);
		_flatColors.push(new ColorTransform());
		_uvCache.push({});
		return dc;
	}

	inline private function __rotateTailInto(pos:Vector3, out:Vector3, hasHoldRot:Bool) {
		if (!hasHoldRot) {
			if (out != pos)
				out.copyFrom(pos);
			return out;
		}

		__segTail.setTo(pos.x - __parentPos.x, pos.y - __parentPos.y, pos.z - __parentPos.z);
		_holdRotQ.rotateVectorInto(__segTail, __segTail);
		__segTail.setTo(__parentPos.x + __segTail.x, __parentPos.y + __segTail.y, (__parentPos.z + __segTail.z) * 0.001 * Config.Z_SCALE);
		return view.transformVectorInto(__segTail, out, __parentPos);
	}

	@:noCompletion
	inline private function evalHoldSegmentInto(basePos:Vector3, params:ArrowData, seg:HoldSegmentBuf, parentTime:Float, parentDistance:Float, doClip:Bool = true):HoldSegmentBuf {
		final holdTime = params.hitTime;
		final holdDistance = params.distance;
		var clipped = false;

		params.hitTime = FlxMath.lerp(parentTime, holdTime, __long);
		params.distance = FlxMath.lerp(parentDistance, holdDistance, __long);

		if (doClip && params.hitten && params.distance < 0) {
			params.distance = 0;
			clipped = true;
		}

		__segPos.copyFrom(basePos);
		final origin = parent.modifiers.getPath(__segPos, params);
		final curZ = origin.pos.z;
		final visuals = origin.visuals;

		seg.origin.setTo(origin.pos.x, origin.pos.y, 0);
		seg.curZ = curZ;
		final safeCurZ = curZ > 0.0001 ? curZ : 0.0001;
		seg.zScale = 1.0 / safeCurZ;
		seg.alpha = visuals.alpha;
		seg.glow = visuals.glow;
		seg.glowR = visuals.glowR;
		seg.glowG = visuals.glowG;
		seg.glowB = visuals.glowB;
		seg.depth = (curZ - 1) * 1000;
		seg.visAngleY = visuals.angleY;
		seg.visSkewX = visuals.skewX;
		seg.visSkewY = visuals.skewY;
		seg.visScaleX = visuals.scaleX;
		seg.visScaleY = visuals.scaleY;
		seg.clipped = clipped;
		return seg;
	}

	@:noCompletion
	inline private function computeHoldEdges(seg:HoldSegmentBuf, ux:Float, uy:Float, size:Float, hasHoldRot:Bool):Void {
		final curX = seg.origin.x;
		final curY = seg.origin.y;
		final zScale = seg.zScale;
		final visAngleY = seg.visAngleY;
		final visSkewX = seg.visSkewX;
		final visSkewY = seg.visSkewY;
		final visScaleX = seg.visScaleX;
		final visScaleY = seg.visScaleY;

		final hasDizzy = __dizzy != 0 && visAngleY != 0;
		var dizzyCos = 1.0;
		var dizzySin = 0.0;
		if (hasDizzy) {
			final hy = visAngleY * __dizzy * FlxAngle.TO_RAD;
			dizzyCos = ModchartUtil.cos(hy);
			dizzySin = ModchartUtil.sin(hy);
		}
		final hasSkew = (visSkewX != 0 || visSkewY != 0);
		if (hasSkew) {
			__matrix.b = visSkewY != 0 ? ModchartUtil.tan(visSkewY * FlxAngle.TO_RAD) : 0;
			__matrix.c = visSkewX != 0 ? ModchartUtil.tan(visSkewX * FlxAngle.TO_RAD) : 0;
		}

		@:privateAccess
		for (i in 0...2) {
			final qOut = (i == 0) ? seg.left : seg.right;
			var lx = (i == 0) ? (-uy * size) : (uy * size);
			var ly = (i == 0) ? (ux * size) : (-ux * size);
			var lz = 0.0;

			if (hasDizzy) {
				// Pure Y-axis rotation: avoids 3 quaternions per edge
				lz = -lx * dizzySin;
				lx = lx * dizzyCos;
			}

			var rx = lx;
			var ry = ly;
			if (hasSkew) {
				final tx = __matrix.__transformX(rx, ry);
				final ty = __matrix.__transformY(rx, ry);
				rx = tx;
				ry = ty;
			}
			rx = rx * zScale * visScaleX;
			ry = ry * zScale * visScaleY;

			__segView.setTo(rx + curX, ry + curY, lz);
			__rotateTailInto(__segView, __segView, hasHoldRot);
			__segView.z *= 0.001;

			if (__segView.z != 0)
				this.view.transformVectorInto(__segView, qOut);
			else
				qOut.copyFrom(__segView);
		}
	}

	private var __long:Float = 0.0;
	private var __rotateX:Float = 0;
	private var __rotateY:Float = 0;
	private var __rotateZ:Float = 0;
	private var __dizzy:Float = 0;
	private var __straight:Float = 0;
	private var __hasParentOutput:Bool = false;
	private var __centered2:Float = 0;

	var __lastLong:Float = 0;
	var __lastC2:Float = 0;
	var __lastDizzy:Float = 0;
	var __lastStraight:Float = 0;

	var __lastRX:Float = 0;
	var __lastRY:Float = 0;
	var __lastRZ:Float = 0;

	var __lastPlayer:Int = -1;

	override public function prepare(item:FlxSprite):Null<DrawCommand> {
		if (item.alpha <= 0 || item.frame == null || item.frame.frame == null)
			return null;

		final player = Adapter.instance.getPlayerFromArrow(item);
		final lane = Adapter.instance.getLaneFromArrow(item);
		return prepareFast(
			item,
			player,
			lane,
			Adapter.instance.arrowHit(item),
			Adapter.instance.getSongPosition(),
			Adapter.instance.getTimeFromArrow(item),
			Adapter.instance.getDefaultReceptorX(lane, player),
			Adapter.instance.getDefaultReceptorY(lane, player),
			Adapter.instance.getHoldParentTime(item),
			Adapter.instance.isHoldEnd(item),
			Adapter.instance.getHoldLength(item),
			Adapter.instance.getHoldSubdivisions(item)
		);
	}

	public function prepareFast(
		item:FlxSprite,
		player:Int,
		lane:Int,
		isHitten:Bool,
		songPos:Float,
		itemHitTime:Float,
		recX:Float,
		recY:Float,
		parentTime:Float,
		isHoldEnd:Bool,
		holdLen:Float,
		holdSubdivs:Int
	):Null<DrawCommand> {
		if (item.alpha <= 0 || item.frame == null || item.frame.frame == null) {
			return null;
		}

		if (Manager.HOLD_SIZE != item.width) {
			Manager.HOLD_SIZE = item.width;
			Manager.HOLD_SIZEDIV2 = item.width * .5;
		}

		var HOLD_SUBDIVISIONS = holdSubdivs;
		if (Config.ADAPTIVE_HOLD_SUBDIVISIONS && HOLD_SUBDIVISIONS > CtxRenderer.adaptiveMaxSubdivisions)
			HOLD_SUBDIVISIONS = CtxRenderer.adaptiveMaxSubdivisions;
		if (HOLD_SUBDIVISIONS <= 0)
			return null;

		__holdBasePos.setTo(
			Manager.ARROW_SIZEDIV2 + recX,
			Manager.ARROW_SIZEDIV2 + recY,
			0
		);

		final dc = acquireCmd(HOLD_SUBDIVISIONS);
		final vertices = dc.vertices;
		final transfTotal = dc.colors;
		var tID = 0;

		var canDraw = false;

		final canUseLast = __lastPlayer == player;

		// refresh global mods percents (precomputed IDs)
		@:privateAccess {
			final mods = parent.modifiers;
			__long = canUseLast ? __lastLong : (__lastLong = mods.__getUnsafe(_longID, player) - mods.__getUnsafe(_shortID, player) + 1);
			__centered2 = canUseLast ? __lastC2 : (__lastC2 = mods.__getUnsafe(_c2ID, player));
			__dizzy = canUseLast ? __lastDizzy : (__lastDizzy = mods.__getUnsafe(_dizzyID, player));
			__rotateX = canUseLast ? __lastRX : (__lastRX = mods.__getUnsafe(_rotXID, player));
			__rotateY = canUseLast ? __lastRY : (__lastRY = mods.__getUnsafe(_rotYID, player));
			__rotateZ = canUseLast ? __lastRZ : (__lastRZ = mods.__getUnsafe(_rotZID, player));
			__straight = canUseLast ? __lastStraight : (__lastStraight = mods.__getUnsafe(_straightID, player));
		}
		__lastPlayer = player;

		final parentDistance = Math.max(0, parentTime - songPos);
		final size = item.frame.frame.width * item.scale.x * .5;
		__holdParentData.hitTime = parentTime;
		__holdParentData.distance = parentDistance;
		__holdParentData.lane = lane;
		__holdParentData.player = player;
		__holdParentData.hitten = isHitten;
		__holdParentData.isTapArrow = true;

		__hasParentOutput = false;
		var hasHoldRot = false;
		if (__rotateX != 0 || __rotateY != 0 || __rotateZ != 0) {
			__segPos.copyFrom(__holdBasePos);
			final pOut = parent.modifiers.getPath(__segPos, __holdParentData);
			__parentPos.setTo(pOut.pos.x, pOut.pos.y, (pOut.pos.z - 1) * 1000);
			__hasParentOutput = true;
			hasHoldRot = ModchartUtil.buildRotationQuaternion(__rotateX, __rotateY, __rotateZ, _holdRotQ);
		}

		final holdHeight:Float = item.frame.frame.height * item.scale.y * Config.HOLD_END_SCALE;
		final holdTimeInterval:Float = (holdLen * ((isHoldEnd ? (Config.PREVENT_SCALED_HOLD_END ? 1 : 0.5) * Config.HOLD_END_SCALE : 1))) / HOLD_SUBDIVISIONS;
		final timeC2 = FlxG.height * 0.25 * __centered2;
		final srcColor = item.colorTransform;
		final srcRM = srcColor != null ? srcColor.redMultiplier : 1.0;
		final srcGM = srcColor != null ? srcColor.greenMultiplier : 1.0;
		final srcBM = srcColor != null ? srcColor.blueMultiplier : 1.0;
		final srcRO = srcColor != null ? srcColor.redOffset : 0.0;
		final srcGO = srcColor != null ? srcColor.greenOffset : 0.0;
		final srcBO = srcColor != null ? srcColor.blueOffset : 0.0;
		final srcAO = srcColor != null ? srcColor.alphaOffset : 0.0;
		final computeTangent = !Config.OPTIMIZE_HOLDS && HOLD_SUBDIVISIONS > 1;

		var timeScale:Float = 1;
		var hasC = false;
		var hasCOff = false;
		var uniformColor = true;
		var lastUx = 0.0;
		var lastUy = 1.0;

		var seg1 = _segA;
		var seg2 = _segB;
		fillArrowParams(__holdParamsA, itemHitTime, songPos, timeC2, lane, player, isHitten, 0);
		evalHoldSegmentInto(__holdBasePos, __holdParamsA, seg1, parentTime, parentDistance);

		final straightAmt = __straight < 0 ? 0.0 : (__straight > 1 ? 1.0 : __straight);
		final startOX = seg1.origin.x;
		final startOY = seg1.origin.y;
		final startOZ = seg1.curZ;
		var endOX = startOX;
		var endOY = startOY;
		var endOZ = startOZ;
		final useStraight = straightAmt > 0 && HOLD_SUBDIVISIONS > 1;
		final fullStraight = straightAmt >= 1.0 && HOLD_SUBDIVISIONS > 1;
		if (useStraight) {
			fillArrowParams(__holdParamsB, itemHitTime, songPos, timeC2, lane, player, isHitten, holdTimeInterval * HOLD_SUBDIVISIONS);
			evalHoldSegmentInto(__holdBasePos, __holdParamsB, _segScratch, parentTime, parentDistance);
			endOX = _segScratch.origin.x;
			endOY = _segScratch.origin.y;
			endOZ = _segScratch.curZ;
		}
		final invSubs = 1.0 / HOLD_SUBDIVISIONS;

		for (subIndex in 0...HOLD_SUBDIVISIONS) {
			final holdTimeProgress = holdTimeInterval * subIndex * timeScale;
			final nextOffset = holdTimeProgress + (holdTimeInterval * timeScale);

			if (fullStraight && !(subIndex == 0 && isHoldEnd && Config.PREVENT_SCALED_HOLD_END)) {
				final t = (subIndex + 1) * invSubs;
				seg2.origin.setTo(startOX + (endOX - startOX) * t, startOY + (endOY - startOY) * t, 0);
				seg2.curZ = startOZ + (endOZ - startOZ) * t;
				final safeZ2 = seg2.curZ > 0.0001 ? seg2.curZ : 0.0001;
				seg2.zScale = 1.0 / safeZ2;
				seg2.alpha = seg1.alpha;
				seg2.glow = seg1.glow;
				seg2.glowR = seg1.glowR;
				seg2.glowG = seg1.glowG;
				seg2.glowB = seg1.glowB;
				seg2.depth = (seg2.curZ - 1.0) * 1000.0;
				seg2.visAngleY = seg1.visAngleY;
				seg2.visSkewX = seg1.visSkewX;
				seg2.visSkewY = seg1.visSkewY;
				seg2.visScaleX = seg1.visScaleX;
				seg2.visScaleY = seg1.visScaleY;
				seg2.clipped = false;
			} else {
				fillArrowParams(__holdParamsB, itemHitTime, songPos, timeC2, lane, player, isHitten, nextOffset);
				evalHoldSegmentInto(__holdBasePos, __holdParamsB, seg2, parentTime, parentDistance);
				if (useStraight) {
					final t = (subIndex + 1) * invSubs;
					final lx = startOX + (endOX - startOX) * t;
					final ly = startOY + (endOY - startOY) * t;
					seg2.origin.x += (lx - seg2.origin.x) * straightAmt;
					seg2.origin.y += (ly - seg2.origin.y) * straightAmt;
				}
			}

			if (subIndex == 0) {
				item._z = seg1.depth;

				if (isHoldEnd && Config.PREVENT_SCALED_HOLD_END) {
					if (seg1.clipped) {
						fillArrowParams(__holdParamsA, itemHitTime, songPos, timeC2, lane, player, isHitten, holdTimeProgress);
						evalHoldSegmentInto(__holdBasePos, __holdParamsA, _segScratch, parentTime, parentDistance, false);
						final rawStartX = _segScratch.origin.x;
						final rawStartY = _segScratch.origin.y;
						final rawStartZ = _segScratch.origin.z;

						var endX = seg2.origin.x;
						var endY = seg2.origin.y;
						var endZ = seg2.origin.z;
						if (seg2.clipped) {
							fillArrowParams(__holdParamsB, itemHitTime, songPos, timeC2, lane, player, isHitten, holdTimeProgress + holdTimeInterval);
							evalHoldSegmentInto(__holdBasePos, __holdParamsB, _segScratch, parentTime, parentDistance, false);
							endX = _segScratch.origin.x;
							endY = _segScratch.origin.y;
							endZ = _segScratch.origin.z;
						}

						final dx = endX - rawStartX;
						final dy = endY - rawStartY;
						final dz = endZ - rawStartZ;
						final rawLength = Math.sqrt(dx * dx + dy * dy + dz * dz);
						if (rawLength > 0) {
							timeScale = (holdHeight / HOLD_SUBDIVISIONS) / rawLength;
							fillArrowParams(__holdParamsB, itemHitTime, songPos, timeC2, lane, player, isHitten, holdTimeInterval * timeScale);
							evalHoldSegmentInto(__holdBasePos, __holdParamsB, seg2, parentTime, parentDistance);
						}
					} else {
						final dx = seg2.origin.x - seg1.origin.x;
						final dy = seg2.origin.y - seg1.origin.y;
						final dz = seg2.origin.z - seg1.origin.z;
						final segLen = Math.sqrt(dx * dx + dy * dy + dz * dz);
						if (segLen > 0) {
							timeScale = (holdHeight / HOLD_SUBDIVISIONS) / segLen;
							fillArrowParams(__holdParamsB, itemHitTime, songPos, timeC2, lane, player, isHitten, holdTimeInterval * timeScale);
							evalHoldSegmentInto(__holdBasePos, __holdParamsB, seg2, parentTime, parentDistance);
						}
					}
				}
			}

			// Finite-difference tangent from seg1 -> seg2 (eliminates extra getPath per segment)
			var ux = lastUx;
			var uy = lastUy;
			if (computeTangent) {
				final dx = seg2.origin.x - seg1.origin.x;
				final dy = seg2.origin.y - seg1.origin.y;
				final len = Math.sqrt(dx * dx + dy * dy);
				if (len > 0.0001) {
					ux = dx / len;
					uy = dy / len;
					lastUx = ux;
					lastUy = uy;
				}
			} else {
				ux = 0.0;
				uy = 1.0;
			}

			if (subIndex == 0)
				computeHoldEdges(seg1, ux, uy, size, hasHoldRot);
			computeHoldEdges(seg2, ux, uy, size, hasHoldRot);

			if (seg1.alpha > 0)
				canDraw = true;

			final vertPos = subIndex * 8;
			vertices[vertPos] = seg1.left.x;
			vertices[vertPos + 1] = seg1.left.y;
			vertices[vertPos + 2] = seg1.right.x;
			vertices[vertPos + 3] = seg1.right.y;
			vertices[vertPos + 4] = seg2.left.x;
			vertices[vertPos + 5] = seg2.left.y;
			vertices[vertPos + 6] = seg2.right.x;
			vertices[vertPos + 7] = seg2.right.y;

			final negGlow = 1 - seg1.glow;
			final absGlow = seg1.glow * 255;

			final ctr = transfTotal[tID++];
			ctr.redMultiplier = negGlow * srcRM;
			ctr.greenMultiplier = negGlow * srcGM;
			ctr.blueMultiplier = negGlow * srcBM;
			ctr.alphaMultiplier = seg1.alpha * item.alpha;
			if (seg1.glow != 0) {
				ctr.redOffset = Math.round(seg1.glowR * absGlow) + srcRO;
				ctr.greenOffset = Math.round(seg1.glowG * absGlow) + srcGO;
				ctr.blueOffset = Math.round(seg1.glowB * absGlow) + srcBO;
			} else {
				ctr.redOffset = srcRO;
				ctr.greenOffset = srcGO;
				ctr.blueOffset = srcBO;
			}
			ctr.alphaOffset = srcAO;

			if (subIndex > 0 && uniformColor) {
				final c0 = transfTotal[0];
				if (ctr.redMultiplier != c0.redMultiplier || ctr.greenMultiplier != c0.greenMultiplier
					|| ctr.blueMultiplier != c0.blueMultiplier || ctr.alphaMultiplier != c0.alphaMultiplier
					|| ctr.redOffset != c0.redOffset || ctr.greenOffset != c0.greenOffset
					|| ctr.blueOffset != c0.blueOffset) {
					uniformColor = false;
				}
			}

			if (ctr.hasRGBMultipliers() || ctr.alphaMultiplier != 1)
				hasC = true;
			if (ctr.hasRGBAOffsets())
				hasCOff = true;

			// Swap buffers so seg1 gets seg2's values (and already-computed edges) without copying
			final tmp = seg1;
			seg1 = seg2;
			seg2 = tmp;
		}

		if (!canDraw)
			return null;

		final frameUV = item.frame.uv;
		final fLeft = #if (flixel >= "6.1.0") frameUV.left #else frameUV.x #end;
		final fRight = #if (flixel >= "6.1.0") frameUV.right #else frameUV.y #end;
		final fTop = #if (flixel >= "6.1.0") frameUV.top #else frameUV.width #end;
		final fBottom = #if (flixel >= "6.1.0") frameUV.bottom #else frameUV.height #end;
		final fAngle = ModchartUtil.getFrameAngle(item);
		final uvCache = _uvCache[_lastSlot];
		if (uvCache.subs != HOLD_SUBDIVISIONS || uvCache.left != fLeft || uvCache.right != fRight
			|| uvCache.top != fTop || uvCache.bottom != fBottom || uvCache.angle != fAngle) {
			ModchartUtil.writeHoldUVT(item, HOLD_SUBDIVISIONS, dc.uvs);
			uvCache.subs = HOLD_SUBDIVISIONS;
			uvCache.left = fLeft;
			uvCache.right = fRight;
			uvCache.top = fTop;
			uvCache.bottom = fBottom;
			uvCache.angle = fAngle;
		}

		dc.parent = item;
		dc.graphic = item.graphic;
		dc.antialiasing = item.antialiasing;
		dc.blend = item.blend;
		dc.cameras = ModchartUtil.resolveCameras(parent, item);
		dc.shader = item.shader;
		dc.indices = getIndices(HOLD_SUBDIVISIONS);
		if (uniformColor) {
			final c0 = transfTotal[0];
			final flat = _flatColors[_lastSlot];
			flat.redMultiplier = c0.redMultiplier;
			flat.greenMultiplier = c0.greenMultiplier;
			flat.blueMultiplier = c0.blueMultiplier;
			flat.alphaMultiplier = c0.alphaMultiplier;
			flat.redOffset = c0.redOffset;
			flat.greenOffset = c0.greenOffset;
			flat.blueOffset = c0.blueOffset;
			flat.alphaOffset = c0.alphaOffset;
			dc.color = flat;
			dc.colors = null;
		} else {
			dc.color = null;
			dc.colors = transfTotal;
		}
		dc.isColored = hasC;
		dc.hasColorOffsets = hasCOff;

		return dc;
	}

	inline private function fillArrowParams(out:ArrowData, hitTime:Float, songPos:Float, timeC2:Float, lane:Int, player:Int, hitten:Bool, posOff:Float):ArrowData {
		out.hitTime = hitTime + posOff + timeC2;
		out.distance = (hitTime - songPos) + posOff + timeC2;
		out.lane = lane;
		out.player = player;
		out.hitten = hitten;
		out.isTapArrow = true;
		return out;
	}
}
