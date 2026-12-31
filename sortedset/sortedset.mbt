///|
/// SortedSet[K] — a set kept in ascending key order.
///
/// Canonical order = ascending key order. Two sets with the same elements
/// therefore share the same fingerprint, regardless of insertion order.
pub struct SortedSet[K] {
  mut keys : Array[K]
  mut fp_cache : UInt64
  mut fp_dirty : Bool
}

///|
pub impl[K : Debug] Debug for SortedSet[K] with fn to_repr(self) -> Repr {
  Repr::ctor("SortedSet", [(Some("keys"), Repr(self.keys))])
}

///|
pub fn[K] SortedSet::new() -> SortedSet[K] {
  { keys: [], fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K : Compare] SortedSet::from_array(arr : Array[K]) -> SortedSet[K] {
  let sorted : Array[K] = []
  let mut i = 0
  while i < arr.length() {
    sorted.push(arr[i])
    i = i + 1
  }
  sorted.sort_by(fn(a : K, b : K) -> Int32 { a.compare(b) })
  let keys : Array[K] = []
  let mut j = 0
  while j < sorted.length() {
    let is_dup = if keys.length() == 0 {
      false
    } else {
      keys[keys.length() - 1].compare(sorted[j]) == 0
    }
    if !is_dup {
      keys.push(sorted[j])
    }
    j = j + 1
  }
  { keys, fp_cache: 0UL, fp_dirty: true, }
}

///|
/// Build from an array that is expected to be sorted ascending and
/// duplicate-free. The precondition is verified in O(n); invalid input falls
/// back to `from_array` (sort + dedupe) instead of corrupting the invariants.
pub fn[K : Compare] SortedSet::from_sorted_array(
  arr : Array[K],
) -> SortedSet[K] {
  let mut ordered = true
  let mut i = 1
  while i < arr.length() {
    if arr[i - 1].compare(arr[i]) >= 0 {
      ordered = false
      break
    }
    i = i + 1
  }
  if !ordered {
    return SortedSet::from_array(arr)
  }
  let keys : Array[K] = []
  let mut j = 0
  while j < arr.length() {
    keys.push(arr[j])
    j = j + 1
  }
  { keys, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K] SortedSet::clone(self : SortedSet[K]) -> SortedSet[K] {
  let keys : Array[K] = []
  let mut i = 0
  while i < self.keys.length() {
    keys.push(self.keys[i])
    i = i + 1
  }
  { keys, fp_cache: self.fp_cache, fp_dirty: self.fp_dirty, }
}

///|
/// Binary search. Returns the index when found, otherwise `-(insert_pos + 1)`.
fn[K : Compare] SortedSet::binary_search(self : SortedSet[K], key : K) -> Int32 {
  let mut lo = 0
  let mut hi = self.keys.length() - 1
  while lo <= hi {
    let mid = lo + (hi - lo) / 2
    let cmp = key.compare(self.keys[mid])
    if cmp == 0 {
      return mid
    } else if cmp < 0 {
      hi = mid - 1
    } else {
      lo = mid + 1
    }
  }
  -(lo + 1)
}

///|
/// Insert a key. Returns `true` when the key was newly added.
pub fn[K : Compare] SortedSet::insert(self : SortedSet[K], key : K) -> Bool {
  let idx = SortedSet::binary_search(self, key)
  if idx >= 0 {
    false
  } else {
    self.keys.insert(-(idx + 1), key)
    self.fp_dirty = true
    true
  }
}

///|
/// Remove a key. Returns `true` when the key existed.
pub fn[K : Compare] SortedSet::remove(self : SortedSet[K], key : K) -> Bool {
  let idx = SortedSet::binary_search(self, key)
  if idx >= 0 {
    ignore(self.keys.remove(idx))
    self.fp_dirty = true
    true
  } else {
    false
  }
}

///|
pub fn[K : Compare] SortedSet::contains(self : SortedSet[K], key : K) -> Bool {
  SortedSet::binary_search(self, key) >= 0
}

///|
pub fn[K] SortedSet::len(self : SortedSet[K]) -> Int32 {
  self.keys.length()
}

///|
pub fn[K] SortedSet::is_empty(self : SortedSet[K]) -> Bool {
  self.keys.length() == 0
}

///|
pub fn[K] SortedSet::clear(self : SortedSet[K]) -> Unit {
  self.keys = []
  self.fp_dirty = true
}

///|
pub fn[K] SortedSet::first(self : SortedSet[K]) -> K? {
  if self.keys.length() == 0 {
    None
  } else {
    Some(self.keys[0])
  }
}

///|
pub fn[K] SortedSet::last(self : SortedSet[K]) -> K? {
  if self.keys.length() == 0 {
    None
  } else {
    Some(self.keys[self.keys.length() - 1])
  }
}

///|
pub fn[K] SortedSet::pop_first(self : SortedSet[K]) -> K? {
  if self.keys.length() == 0 {
    None
  } else {
    let key = self.keys[0]
    ignore(self.keys.remove(0))
    self.fp_dirty = true
    Some(key)
  }
}

///|
pub fn[K] SortedSet::pop_last(self : SortedSet[K]) -> K? {
  match self.keys.pop() {
    Some(key) => {
      self.fp_dirty = true
      Some(key)
    }
    None => None
  }
}

///|
/// Largest element `<= key`.
pub fn[K : Compare] SortedSet::floor(self : SortedSet[K], key : K) -> K? {
  let idx = SortedSet::binary_search(self, key)
  if idx >= 0 {
    Some(self.keys[idx])
  } else {
    let pos = -(idx + 1)
    if pos > 0 {
      Some(self.keys[pos - 1])
    } else {
      None
    }
  }
}

///|
/// Smallest element `>= key`.
pub fn[K : Compare] SortedSet::ceil(self : SortedSet[K], key : K) -> K? {
  let idx = SortedSet::binary_search(self, key)
  let pos = if idx >= 0 { idx } else { -(idx + 1) }
  if pos < self.keys.length() {
    Some(self.keys[pos])
  } else {
    None
  }
}

///|
/// Elements in the closed range `[from, to]`, ascending.
pub fn[K : Compare] SortedSet::range(
  self : SortedSet[K],
  from : K,
  to : K,
) -> Array[K] {
  if self.keys.length() == 0 || from.compare(to) > 0 {
    return []
  }
  let idx = SortedSet::binary_search(self, from)
  let lo = if idx >= 0 { idx } else { -(idx + 1) }
  let result : Array[K] = []
  let mut i = lo
  while i < self.keys.length() {
    if self.keys[i].compare(to) <= 0 {
      result.push(self.keys[i])
    } else {
      break
    }
    i = i + 1
  }
  result
}

///|
pub fn[K] SortedSet::get_index(self : SortedSet[K], index : Int32) -> K? {
  if index >= 0 && index < self.keys.length() {
    Some(self.keys[index])
  } else {
    None
  }
}

///|
pub fn[K : Compare] SortedSet::get_index_of(
  self : SortedSet[K],
  key : K,
) -> Int32? {
  let idx = SortedSet::binary_search(self, key)
  if idx >= 0 {
    Some(idx)
  } else {
    None
  }
}

///|
pub fn[K] SortedSet::each(self : SortedSet[K], f : (K) -> Unit) -> Unit {
  let mut i = 0
  while i < self.keys.length() {
    f(self.keys[i])
    i = i + 1
  }
}

///|
pub fn[K] SortedSet::iter(self : SortedSet[K]) -> Iter[K] {
  self.keys.iter()
}

///|
pub fn[K] SortedSet::rev_iter(self : SortedSet[K]) -> Iter[K] {
  self.keys.rev_iter()
}

///|
pub fn[K] SortedSet::to_array(self : SortedSet[K]) -> Array[K] {
  self.keys.iter().to_array()
}

///|
pub fn[K] SortedSet::keys_array(self : SortedSet[K]) -> Array[K] {
  SortedSet::to_array(self)
}

///|
pub fn[K] SortedSet::retain(self : SortedSet[K], pred : (K) -> Bool) -> Unit {
  let kept : Array[K] = []
  let mut i = 0
  while i < self.keys.length() {
    if pred(self.keys[i]) {
      kept.push(self.keys[i])
    }
    i = i + 1
  }
  self.keys = kept
  self.fp_dirty = true
}

///|
pub fn[K] SortedSet::filter(
  self : SortedSet[K],
  pred : (K) -> Bool,
) -> SortedSet[K] {
  let kept : Array[K] = []
  let mut i = 0
  while i < self.keys.length() {
    if pred(self.keys[i]) {
      kept.push(self.keys[i])
    }
    i = i + 1
  }
  { keys: kept, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K : Compare] SortedSet::union(
  self : SortedSet[K],
  other : SortedSet[K],
) -> SortedSet[K] {
  let keys : Array[K] = []
  let mut i = 0
  let mut j = 0
  while i < self.keys.length() && j < other.keys.length() {
    let cmp = self.keys[i].compare(other.keys[j])
    if cmp < 0 {
      keys.push(self.keys[i])
      i = i + 1
    } else if cmp > 0 {
      keys.push(other.keys[j])
      j = j + 1
    } else {
      keys.push(self.keys[i])
      i = i + 1
      j = j + 1
    }
  }
  while i < self.keys.length() {
    keys.push(self.keys[i])
    i = i + 1
  }
  while j < other.keys.length() {
    keys.push(other.keys[j])
    j = j + 1
  }
  { keys, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K : Compare] SortedSet::intersect(
  self : SortedSet[K],
  other : SortedSet[K],
) -> SortedSet[K] {
  let keys : Array[K] = []
  let mut i = 0
  let mut j = 0
  while i < self.keys.length() && j < other.keys.length() {
    let cmp = self.keys[i].compare(other.keys[j])
    if cmp < 0 {
      i = i + 1
    } else if cmp > 0 {
      j = j + 1
    } else {
      keys.push(self.keys[i])
      i = i + 1
      j = j + 1
    }
  }
  { keys, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K : Compare] SortedSet::difference(
  self : SortedSet[K],
  other : SortedSet[K],
) -> SortedSet[K] {
  let keys : Array[K] = []
  let mut i = 0
  let mut j = 0
  while i < self.keys.length() && j < other.keys.length() {
    let cmp = self.keys[i].compare(other.keys[j])
    if cmp < 0 {
      keys.push(self.keys[i])
      i = i + 1
    } else if cmp > 0 {
      j = j + 1
    } else {
      i = i + 1
      j = j + 1
    }
  }
  while i < self.keys.length() {
    keys.push(self.keys[i])
    i = i + 1
  }
  { keys, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K : Compare] SortedSet::symmetric_difference(
  self : SortedSet[K],
  other : SortedSet[K],
) -> SortedSet[K] {
  let keys : Array[K] = []
  let mut i = 0
  let mut j = 0
  while i < self.keys.length() && j < other.keys.length() {
    let cmp = self.keys[i].compare(other.keys[j])
    if cmp < 0 {
      keys.push(self.keys[i])
      i = i + 1
    } else if cmp > 0 {
      keys.push(other.keys[j])
      j = j + 1
    } else {
      i = i + 1
      j = j + 1
    }
  }
  while i < self.keys.length() {
    keys.push(self.keys[i])
    i = i + 1
  }
  while j < other.keys.length() {
    keys.push(other.keys[j])
    j = j + 1
  }
  { keys, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn[K : Compare] SortedSet::is_subset(
  self : SortedSet[K],
  other : SortedSet[K],
) -> Bool {
  if self.keys.length() > other.keys.length() {
    return false
  }
  let mut i = 0
  let mut j = 0
  while i < self.keys.length() && j < other.keys.length() {
    let cmp = self.keys[i].compare(other.keys[j])
    if cmp < 0 {
      return false
    } else if cmp > 0 {
      j = j + 1
    } else {
      i = i + 1
      j = j + 1
    }
  }
  i == self.keys.length()
}

///|
pub fn[K : Compare] SortedSet::is_superset(
  self : SortedSet[K],
  other : SortedSet[K],
) -> Bool {
  SortedSet::is_subset(other, self)
}

///|
pub fn[K : Compare] SortedSet::is_disjoint(
  self : SortedSet[K],
  other : SortedSet[K],
) -> Bool {
  let mut i = 0
  let mut j = 0
  while i < self.keys.length() && j < other.keys.length() {
    let cmp = self.keys[i].compare(other.keys[j])
    if cmp < 0 {
      i = i + 1
    } else if cmp > 0 {
      j = j + 1
    } else {
      return false
    }
  }
  true
}

///|
pub impl[K] @traits.Collection for SortedSet[K] with fn len(self) -> Int32 {
  self.keys.length()
}

///|
pub impl[K] @traits.Collection for SortedSet[K] with fn is_empty(self) -> Bool {
  self.keys.length() == 0
}

///|
pub impl[K : Compare + Hash + Eq] @traits.Deterministic for SortedSet[K] with fn fingerprint(
  self,
) -> UInt64 {
  if !self.fp_dirty {
    return self.fp_cache
  }
  let mut h = @fp.fnv_offset_basis
  let mut i = 0
  while i < self.keys.length() {
    h = @fp.fnv1a_hash_int(i, h)
    h = @fp.fnv1a_hash_int(Hash::hash(self.keys[i]), h)
    i = i + 1
  }
  self.fp_cache = h
  self.fp_dirty = false
  h
}

///|
pub impl[K : Compare + Hash + Eq] @traits.Deterministic for SortedSet[K] with fn ordered_eq(
  self,
  other,
) -> Bool {
  if self.keys.length() != other.keys.length() {
    return false
  }
  let mut i = 0
  while i < self.keys.length() {
    if self.keys[i] != other.keys[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
pub impl[K : Eq] Eq for SortedSet[K] with fn equal(
  self : SortedSet[K],
  other : SortedSet[K],
) -> Bool {
  if self.keys.length() != other.keys.length() {
    return false
  }
  let mut i = 0
  while i < self.keys.length() {
    if self.keys[i] != other.keys[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
pub extend SortedSet with @traits.Deterministic::{fingerprint, ordered_eq}
