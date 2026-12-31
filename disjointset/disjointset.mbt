///|
pub struct DisjointSet {
  parent : Array[Int32]
  rank : Array[Int32]
  size : Array[Int32]
  mut count : Int32
  mut fp_cache : UInt64
  mut fp_dirty : Bool
}

///|
pub impl Debug for DisjointSet with fn to_repr(self) -> Repr {
  Repr::ctor("DisjointSet", [
    (Some("parent"), Repr(self.parent)),
    (Some("rank"), Repr(self.rank)),
    (Some("count"), Repr(self.count)),
  ])
}

///|
pub fn DisjointSet::new(size : Int32) -> DisjointSet {
  let n = if size <= 0 { 0 } else { size }
  let parent = Array::makei(n, fn(i : Int32) -> Int32 { i })
  let rank = Array::make(n, 0)
  let sizes = Array::make(n, 1)
  { parent, rank, size: sizes, count: n, fp_cache: 0UL, fp_dirty: true, }
}

///|
pub fn DisjointSet::clear(self : DisjointSet) -> Unit {
  let mut i = 0
  while i < self.parent.length() {
    self.parent[i] = i
    self.rank[i] = 0
    self.size[i] = 1
    i = i + 1
  }
  self.count = self.parent.length()
  self.fp_dirty = true
}

///|
pub fn DisjointSet::from_array(
  size : Int32,
  pairs : Array[(Int32, Int32)],
) -> DisjointSet {
  let ds = DisjointSet::new(size)
  let mut i = 0
  while i < pairs.length() {
    ignore(DisjointSet::union(ds, pairs[i].0, pairs[i].1))
    i = i + 1
  }
  ds
}

///|
pub fn DisjointSet::find(self : DisjointSet, x : Int32) -> Int32 {
  if x < 0 || x >= self.parent.length() {
    return -1
  }
  if self.parent[x] != x {
    self.parent[x] = DisjointSet::find(self, self.parent[x])
  }
  self.parent[x]
}

///|
pub fn DisjointSet::union(self : DisjointSet, x : Int32, y : Int32) -> Bool {
  let rx = DisjointSet::find(self, x)
  let ry = DisjointSet::find(self, y)
  if rx == -1 || ry == -1 {
    return false
  }
  if rx == ry {
    return false
  }
  if self.rank[rx] < self.rank[ry] {
    self.parent[rx] = ry
    self.size[ry] = self.size[ry] + self.size[rx]
  } else if self.rank[rx] > self.rank[ry] {
    self.parent[ry] = rx
    self.size[rx] = self.size[rx] + self.size[ry]
  } else {
    self.parent[ry] = rx
    self.rank[rx] = self.rank[rx] + 1
    self.size[rx] = self.size[rx] + self.size[ry]
  }
  self.count = self.count - 1
  self.fp_dirty = true
  true
}

///|
pub fn DisjointSet::connected(self : DisjointSet, x : Int32, y : Int32) -> Bool {
  let rx = DisjointSet::find(self, x)
  let ry = DisjointSet::find(self, y)
  rx != -1 && ry != -1 && rx == ry
}

///|
pub fn DisjointSet::component_count(self : DisjointSet) -> Int32 {
  self.count
}

///|
pub fn DisjointSet::size(self : DisjointSet) -> Int32 {
  self.parent.length()
}

///|
pub fn DisjointSet::component_size(self : DisjointSet, x : Int32) -> Int32 {
  let root = DisjointSet::find(self, x)
  if root == -1 {
    return 0
  }
  self.size[root]
}

///|
pub fn DisjointSet::len(self : DisjointSet) -> Int32 {
  self.parent.length()
}

///|
pub fn DisjointSet::is_empty(self : DisjointSet) -> Bool {
  self.parent.length() == 0
}

///|
pub impl @traits.Collection for DisjointSet with fn len(self) -> Int32 {
  self.parent.length()
}

///|
pub impl @traits.Collection for DisjointSet with fn is_empty(self) -> Bool {
  self.parent.length() == 0
}

///|
pub impl @traits.Deterministic for DisjointSet with fn fingerprint(self) -> UInt64 {
  if !self.fp_dirty {
    return self.fp_cache
  }
  let n = self.parent.length()
  let mut i = 0
  while i < n {
    ignore(DisjointSet::find(self, i))
    i = i + 1
  }
  // Canonicalize: relabel roots so the minimum element in each component is the root
  DisjointSet::canonicalize_roots(self)
  let mut h = @fp.fnv_offset_basis
  h = @fp.fnv1a_hash_int(self.count, h)
  i = 0
  while i < n {
    h = @fp.fnv1a_hash_int(self.parent[i], h)
    h = @fp.fnv1a_hash_int(self.rank[i], h)
    h = @fp.fnv1a_hash_int(self.size[i], h)
    i = i + 1
  }
  self.fp_cache = h
  self.fp_dirty = false
  h
}

///|
fn DisjointSet::canonicalize_roots(self : DisjointSet) -> Unit {
  // After full path compression, relabel roots so the minimum element
  // in each component is the root. This guarantees logically equivalent
  // DisjointSets (same components) produce identical fingerprints
  // regardless of the union sequence that created them.
  let n = self.parent.length()
  // Find the minimum element for each component root
  let min_in_comp : Array[Int32] = Array::makei(n, fn(i) -> Int32 { i })
  let mut i = 0
  while i < n {
    let root = self.parent[i]
    if i < min_in_comp[root] {
      min_in_comp[root] = i
    }
    i = i + 1
  }
  // Reassign all elements to their canonical root and transfer state
  i = 0
  while i < n {
    let root = self.parent[i]
    let new_root = min_in_comp[root]
    if new_root != root {
      if i == root {
        // This is the old root: transfer size to new root
        self.size[new_root] = self.size[root]
      }
      self.parent[i] = new_root
    }
    i = i + 1
  }
  // Reset stale sizes: non-root elements get size 1
  i = 0
  while i < n {
    if self.parent[i] == i {
      // Roots get rank 1 (tree is flat after path compression + canonicalization)
      self.rank[i] = 1
    } else {
      self.size[i] = 1
      self.rank[i] = 0
    }
    i = i + 1
  }
  // Ensure the canonical root points to itself (not a stale old root)
  i = 0
  while i < n {
    let r = min_in_comp[i]
    if r != i && self.parent[r] == i {
      self.parent[r] = r
    }
    i = i + 1
  }
}

///|
pub impl @traits.Deterministic for DisjointSet with fn ordered_eq(self, other) -> Bool {
  let n = self.parent.length()
  if n != other.parent.length() {
    return false
  }
  if self.count != other.count {
    return false
  }
  let mut i = 0
  while i < n {
    ignore(DisjointSet::find(self, i))
    i = i + 1
  }
  i = 0
  while i < n {
    ignore(DisjointSet::find(other, i))
    i = i + 1
  }
  // Canonicalize both sets to ensure logical equivalence comparison
  DisjointSet::canonicalize_roots(self)
  DisjointSet::canonicalize_roots(other)
  i = 0
  while i < n {
    if self.parent[i] != other.parent[i] {
      return false
    }
    if self.rank[i] != other.rank[i] {
      return false
    }
    if self.size[i] != other.size[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
pub fn DisjointSet::all_components(self : DisjointSet) -> Array[Array[Int32]] {
  let n = self.parent.length()
  // First pass: compute root for all elements (with path compression)
  let mut i = 0
  while i < n {
    ignore(DisjointSet::find(self, i))
    i = i + 1
  }
  // Build root→index map: first count elements per root
  let root_count : Array[Int32] = Array::make(n, 0)
  i = 0
  while i < n {
    let r = self.parent[i]
    root_count[r] = root_count[r] + 1
    i = i + 1
  }
  // Allocate result arrays
  let root_components : Array[Array[Int32]] = Array::make(n, [])
  i = 0
  while i < n {
    if root_count[i] > 0 {
      root_components[i] = Array::make(root_count[i], 0)
    }
    i = i + 1
  }
  // Track fill position per root
  let fill_pos : Array[Int32] = Array::make(n, 0)
  i = 0
  while i < n {
    let r = self.parent[i]
    let pos = fill_pos[r]
    root_components[r][pos] = i
    fill_pos[r] = pos + 1
    i = i + 1
  }
  // Collect non-empty components
  let result : Array[Array[Int32]] = []
  i = 0
  while i < n {
    if root_count[i] > 0 {
      result.push(root_components[i])
    }
    i = i + 1
  }
  result
}

///|
pub fn DisjointSet::component_elements(
  self : DisjointSet,
  x : Int32,
) -> Array[Int32] {
  let root = DisjointSet::find(self, x)
  if root == -1 {
    return []
  }
  let result : Array[Int32] = []
  let mut i = 0
  while i < self.parent.length() {
    if DisjointSet::find(self, i) == root {
      result.push(i)
    }
    i = i + 1
  }
  result
}

///|
pub extend DisjointSet with @traits.Deterministic::{fingerprint, ordered_eq}
