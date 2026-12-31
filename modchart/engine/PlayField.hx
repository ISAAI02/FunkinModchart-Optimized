package modchart.engine;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxAngle;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase.EaseFunction;
import modchart.backend.core.Node.NodeFunction;
import modchart.backend.graphics.*;
import modchart.backend.graphics.renderers.*;
import modchart.backend.util.ModchartUtil;
import modchart.engine.events.types.*;
import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;

/**
 * PARENTED TRANSFORMATION TODOS:
 * - [!] `x` / `y` (this autoticly allows motion variables, which are unusable by default (`moves = false`))
 * - [!] `origin`
 * - [!] `offset`
 * - [!] `scale`
 * - [!] `angle`
 * - [!] `scrollFactor`
 * - `clipRect`
 * - `color` / `colorTransform`
 * - `shader` (i dont think this is possible..?... just in case leaving this in TODOs yet)
 * - `blend` (same as shader...)
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class PlayField extends FlxSprite {
	public var context:Context;

	public var events:EventManager;
	public var modifiers:ModifierGroup;

	public var view(get, never):View3D;

	public var skew(default, null):FlxPoint = FlxPoint.get();

	var _skewMatrix:Matrix = new Matrix();

	function get_view()
		return context.view;

	public function new() {
		super();

		moves = false;

		events = new EventManager(this);
		modifiers = new ModifierGroup(this);

		context = new Context(this);

		// default mods
		addModifier('reverse');
		addModifier('confusion');
		addModifier('stealth');
		addModifier('skew');
		addModifier('zoom');

		setPercent('arrowPathAlpha', 1, -1);
		setPercent('arrowPathThickness', 2, -1);
		setPercent('rotateHoldY', 1, -1);

		frameWidth = FlxG.width;
		frameHeight = FlxG.height;

		updateHitbox();
	}

	public inline function getModID(name:String):Int
		return modifiers.getModID(name);

	public inline function setPercentByID(id:Int, value:Float, player:Int = -1):Void
		modifiers.setPercentByID(id, value, player);

	public inline function getPercentByID(id:Int, player:Int):Float
		return modifiers.getPercentByID(id, player);

	public inline function setPercent(name:String, value:Float, player:Int = -1)
		return modifiers.setPercent(name, value, player);

	public inline function getPercent(name:String, player:Int)
		return modifiers.getPercent(name, player);

	public inline function addModifier(name:String)
		return modifiers.addModifier(name);

	public inline function addScriptedModifier(name:String, instance:Modifier)
		return modifiers.addScriptedModifier(name, instance);

	public inline function addEvent(event:Event) {
		events.add(event);
	}

	// Fast numeric-ID timeline API (zero String hashing / lookup, no recursion)
	public inline function setByID(id:Int, beat:Float, value:Float, player:Int = -1):Void {
		if (player == -1) {
			for (curField in 0...Adapter.instance.getPlayerCount())
				addEvent(SetEvent.createByID(id, beat, value, curField, events));
			return;
		}
		addEvent(SetEvent.createByID(id, beat, value, player, events));
	}

	public inline function easeByID(id:Int, beat:Float, length:Float, value:Float = 1, easeFunc:EaseFunction, player:Int = -1):Void {
		if (player == -1) {
			for (curField in 0...Adapter.instance.getPlayerCount())
				addEvent(EaseEvent.createByID(id, beat, length, value, easeFunc, curField, events));
			return;
		}
		addEvent(EaseEvent.createByID(id, beat, length, value, easeFunc, player, events));
	}

	public inline function addByID(id:Int, beat:Float, length:Float, addition:Float = 1, easeFunc:EaseFunction, player:Int = -1):Void {
		if (player == -1) {
			for (curField in 0...Adapter.instance.getPlayerCount())
				addEvent(AddEvent.createByID(id, beat, length, addition, easeFunc, curField, events));
			return;
		}
		addEvent(AddEvent.createByID(id, beat, length, addition, easeFunc, player, events));
	}

	public inline function setAddByID(id:Int, beat:Float, valueToAdd:Float, player:Int = -1):Void {
		final value = getPercentByID(id, player == -1 ? 0 : player) + valueToAdd;
		if (player == -1) {
			for (curField in 0...Adapter.instance.getPlayerCount())
				addEvent(SetEvent.createByID(id, beat, value, curField, events));
			return;
		}
		addEvent(SetEvent.createByID(id, beat, value, player, events));
	}

	// Legacy String-based API (delegates to numeric-ID core)
	public inline function set(name:String, beat:Float, value:Float, player:Int = -1):Void {
		setByID(getModID(name), beat, value, player);
	}

	public inline function ease(name:String, beat:Float, length:Float, value:Float = 1, easeFunc:EaseFunction, player:Int = -1):Void {
		easeByID(getModID(name), beat, length, value, easeFunc, player);
	}

	public inline function add(name:String, beat:Float, length:Float, addition:Float = 1, easeFunc:EaseFunction, player:Int = -1):Void {
		addByID(getModID(name), beat, length, addition, easeFunc, player);
	}

	public inline function setAdd(name:String, beat:Float, valueToAdd:Float, player:Int = -1):Void {
		setAddByID(getModID(name), beat, valueToAdd, player);
	}

	public inline function repeater(beat:Float, length:Float, callback:Event->Void):Void
		addEvent(new RepeaterEvent(beat, length, callback, events));

	public inline function callback(beat:Float, callback:Event->Void):Void
		addEvent(new Event(beat, callback, events));

	public inline function alias(name:String, alias:String) {
		aliases.push({
			parent: name,
			alias: alias
		});
	}

	private var aliases:Array<ModAlias> = [];
	private var nodes:Array<Node> = [];

	/**
	 * Register a node.
	 * @param input Input Aux Mods
	 * @param output Output Mods
	 * @param func Processor function, Array<InputModPercs> -> Array<OutputModPercs>
	 */
	public inline function node(input:Array<String>, output:Array<String>, func:NodeFunction) {
		nodes.push({
			input: input,
			output: output,
			func: func
		});
	}

	// EXPERIMENTAL
	// FIXME
	// Warning: If a node has 'drunk' by example in his output
	// and u made a ease on drunk and u made a ease on the node
	// input, the eases may overlap, causing visuals issues.
	private var _nodeEntryPercs:Array<Float> = [];

	public function updateNodes() {
		final nodeCount = nodes.length;
		if (nodeCount == 0)
			return;

		final playerCount = Adapter.instance.getPlayerCount();
		for (player in 0...playerCount) {
			for (nIdx in 0...nodeCount) {
				final node = nodes[nIdx];
				if (node == null)
					continue;

				final inLen = node.input.length;
				if (_nodeEntryPercs.length != inLen)
					_nodeEntryPercs.resize(inLen);

				for (i in 0...inLen)
					_nodeEntryPercs[i] = getPercent(node.input[i], player);

				final outPercs = node.func(_nodeEntryPercs, player);
				if (outPercs == null)
					continue;

				final nbl = node.output.length;
				final outLen = outPercs.length;
				for (i in 0...nbl) {
					if (i >= outLen)
						break;
					final prc = outPercs[i];
					if (!Math.isNaN(prc) && prc != 0)
						setPercent(node.output[i], prc, player);
				}
			}
		}
	}

	override function update(elapsed:Float):Void {
		// Update Event Timeline
		events.update(Adapter.instance.getCurrentBeat());

		updateNodes();

		super.update(elapsed);
	}

	override public function draw() {}

	override public function destroy() {
		super.destroy();
	}

	private function getVisibility(obj:flixel.FlxObject) {
		@:bypassAccessor obj.visible = false;
		return obj._fmVisible;
	}

	@:noCompletion public inline function hasFieldTransform():Bool {
		return flipX || flipY || scale.x != 1 || scale.y != 1 || angle != 0 || skew.x != 0 || skew.y != 0 || offset.x != 0 || offset.y != 0;
	}

	private function transformCmd(cmd:DrawCommand) {
		// Fast-exit when PlayField has no transform (99% of songs)
		if (!hasFieldTransform()) {
			return cmd;
		}

		final vertex = cmd.vertices;
		final vc = vertex.length >> 1;

		final matrix = this._matrix;
		matrix.identity();

		if (flipX) {
			matrix.scale(-1, 1);
			matrix.translate(width, 0);
		}

		if (flipY) {
			matrix.scale(1, -1);
			matrix.translate(0, height);
		}

		matrix.translate(-origin.x, -origin.y);
		matrix.scale(scale.x, scale.y);

		if (bakedRotationAngle <= 0) {
			updateTrig();
			if (angle != 0)
				matrix.rotateWithTrig(_cosAngle, _sinAngle);
		}

		if (skew.x != 0 || skew.y != 0) {
			updateSkewMatrix();
			_matrix.concat(_skewMatrix);
		}

		_point.set().subtractPoint(offset);
		_point.add(origin.x, origin.y);
		matrix.translate(_point.x, _point.y);

		for (c in 0...vc) {
			final i = c << 1;
			final x = vertex[i];
			final y = vertex[i + 1];

			vertex[i] = matrix.transformX(x, y);
			vertex[i + 1] = matrix.transformY(x, y);
		}

		return cmd;
	}

	function updateSkewMatrix():Void {
		_skewMatrix.identity();

		if (skew.x != 0 || skew.y != 0) {
			_skewMatrix.b = Math.tan(skew.y * FlxAngle.TO_RAD);
			_skewMatrix.c = Math.tan(skew.x * FlxAngle.TO_RAD);
		}
	}
}
