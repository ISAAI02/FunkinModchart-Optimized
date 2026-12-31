package modchart.backend.core;

import haxe.ds.IntMap;
import haxe.ds.Vector;

// Compact dense 2D vector backed by case-insensitive hashed IDs (L1 cache friendly)
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class PercentArray {
	private var vector:Vector<Vector<Float>>;
	private var slotMap:IntMap<Int>;
	private var nextSlot:Int = 0;

	public function new() {
		vector = new Vector<Vector<Float>>(128);
		slotMap = new IntMap<Int>();
	}

	@:noDebug @:noCompletion inline private function __rawHash(key:String):Int {
		var hash:Int = 0;
		final len = key.length;
		for (i in 0...len) {
			var c = StringTools.unsafeCodeAt(key, i);
			if (c >= 65 && c <= 90)
				c += 32;
			hash = hash * 31 + c;
		}
		return hash;
	}

	@:noDebug @:noCompletion inline private function ensureCapacity(slot:Int):Void {
		if (slot >= vector.length) {
			var newSize = vector.length * 2;
			while (newSize <= slot)
				newSize *= 2;
			final next = new Vector<Vector<Float>>(newSize);
			Vector.blit(vector, 0, next, 0, vector.length);
			vector = next;
		}
	}

	// Returns a compact sequential slot ID (case-insensitive, allocates a slot if new)
	@:noDebug @:noCompletion inline public function __hashKey(key:String):Int {
		final h = __rawHash(key);
		var slot = slotMap.get(h);
		if (slot == null) {
			slot = nextSlot++;
			ensureCapacity(slot);
			slotMap.set(h, slot);
		}
		return slot;
	}

	@:noDebug
	inline public function set(key:String, value:Vector<Float>):Void
		setUnsafe(__hashKey(key), value);

	@:noDebug
	public function get(key:String):Vector<Float> {
		final slot = slotMap.get(__rawHash(key));
		return slot != null ? vector.get(slot) : null;
	}

	@:noDebug
	inline public function getUnsafe(id:Int):Vector<Float>
		return (id >= 0 && id < vector.length) ? vector.get(id) : null;

	@:noDebug
	inline public function setUnsafe(id:Int, value:Vector<Float>):Void {
		ensureCapacity(id);
		vector.set(id, value);
	}
}
