/// How long a learned verse waits before it comes back for review, in days.
/// Box 0 is due tomorrow, box 5 in two months.
const List<int> kReviewDays = <int>[1, 3, 7, 14, 30, 60];

/// The box a verse moves to after a lesson.
///
/// A verse seen for the first time starts in box 0. One or two stars do not
/// move it up: the verse was not well known yet. Three stars move it one box.
int nextReviewBox(int previousBox, int stars) {
  final int box = previousBox < 0 ? 0 : previousBox;
  if (stars < 2) return box;
  final int next = box + 1;
  return next > kReviewDays.length - 1 ? kReviewDays.length - 1 : next;
}

/// The day the verse comes back, counted from [day].
DateTime nextReviewDue(DateTime day, int box) {
  final int safeBox = box.clamp(0, kReviewDays.length - 1);
  return DateTime(day.year, day.month, day.day)
      .add(Duration(days: kReviewDays[safeBox]));
}
