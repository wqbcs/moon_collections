///|
struct TestCollection {
  val : Int32
}

///|
pub fn TestCollection::new(v : Int32) -> TestCollection {
  { val: v, }
}

///|
pub impl @traits.Collection for TestCollection with fn len(self) -> Int32 {
  self.val
}

///|
pub impl @traits.Collection for TestCollection with fn is_empty(self) -> Bool {
  self.val == 0
}

///|
pub impl @traits.Deterministic for TestCollection with fn fingerprint(_self) -> UInt64 {
  42UL
}

///|
pub impl @traits.Deterministic for TestCollection with fn ordered_eq(
  self,
  other,
) -> Bool {
  self.val == other.val
}

///|
test "collection_trait_has_len_and_is_empty" {
  let tc = TestCollection::new(5)
  assert_true(!@traits.Collection::is_empty(tc))
  assert_true(@traits.Collection::len(tc) == 5)

  let empty = TestCollection::new(0)
  assert_true(@traits.Collection::is_empty(empty))
}

///|
test "deterministic_trait_extends_collection" {
  let a = TestCollection::new(10)
  assert_true(@traits.Deterministic::fingerprint(a) == 42UL)
  assert_true(@traits.Collection::len(a) == 10)

  let b = TestCollection::new(10)
  assert_true(@traits.Deterministic::ordered_eq(a, b))
}
