/// Состояние candidate pair в checklist (§6.1.2.6).
enum PairState {
  frozen,
  waiting,
  inProgress,
  succeeded,
  failed,
}
