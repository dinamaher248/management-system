class Customer {
  final int id;

  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  //حساب قديم
  final double openingTomatoDebt;
  final int openingCrates;
  final double openingDepositPaid;
  final String createdAt;

  /// الطماطم
  final double tomatoQuantity; // كمية الطماطم (كيلو أو وحدة)
  final double tomatoAmount; // إجمالي سعر الطماطم المستحق على العميل

  /// الأقفاص
  final int cratesTaken; // إجمالي الأقفاص التي خرجت للعميل
  final int cratesReturned; // إجمالي الأقفاص التي رجعت من العميل

  /// المدفوعات
  final double paidAmount; // إجمالي المبالغ المحصّلة نقداً (تحصيل ديون فقط)
  final double depositPaid; // إجمالي رهون الأقفاص المصروفة للعميل
  final double
  depositReceived; // *** جديد *** رهن استلمه التاجر من العميل مقدماً
  final double cratePrice; // سعر القفص الواحد (رهن)

  Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    required this.createdAt,
    required this.openingTomatoDebt,
    required this.openingCrates,
    required this.openingDepositPaid,

    required this.tomatoQuantity,
    required this.tomatoAmount, // سعر الطماطم الكلية
    required this.cratePrice, //
    required this.cratesTaken,
    required this.cratesReturned,
    required this.paidAmount,
    required this.depositPaid,
    this.depositReceived = 0,
  });

  /// عدد الأقفاص المتبقية عند العميل (ذهبت ولم ترجع)
  // 1. عدد الأقفاص اللي لسه عنده (العهدة)
  int get remainingCrates => (openingCrates + cratesTaken) - cratesReturned;

  /// قيمة رهن الأقفاص المتبقية عند العميل (لم ترجع)
  /// = عدد الأقفاص المتبقية × سعر القفص
  /// ── معلومة منفصلة فقط، لا تدخل في صافي الحساب ──
  double get cratesDepositBalance => remainingCrates * cratePrice;

  /// قيمة رهن الأقفاص المرتجعة = عدد الأقفاص المرتجعة × سعر القفص
  /// ── معلومة منفصلة فقط، لا تدخل في صافي الحساب ──
  double get customerCredit => cratesReturned * cratePrice;
  double get openingCredit => openingCrates * cratePrice;

  /// ديون الطماطم = إجمالي سعر الطماطم - المبالغ المحصّلة
  /// هذا هو المبلغ المتبقي من ثمن الطماطم فقط (بدون أي رهن)
  double get customerDebt => (openingTomatoDebt + tomatoAmount) - paidAmount;

  /// إجمالي قيمة رهن جميع الأقفاص (ذهبت للعميل)
  /// ── معلومة منفصلة فقط، لا تدخل في صافي الحساب ──
  double get totalCratesDeposit => cratesTaken * cratePrice;

  /// صافي ديون الطماطم (فلوس البضاعة بس) — نفس customerDebt
  double get totalTomatoDebt => (openingTomatoDebt + tomatoAmount) - paidAmount;

  /// الرهن المستحق رده للعميل (القابل للاسترداد)
  /// ── معلومة منفصلة فقط تُعرض لوحدها، لا تدخل في صافي الحساب أو الربح ──
  /// القاعدة:
  ///   1. لا يُصرف رهن إلا إذا كان العميل قد دفع رهناً فعلاً (deposit_received > 0)
  ///   2. الحد الأقصى = ما دفعه العميل فعلاً (deposit_received)
  ///   3. المبلغ المستحق = min(deposit_received, cratesReturned * cratePrice)
  ///   4. يُطرح ما سبق صرفه (deposit_paid)
  ///   5. النتيجة لا تقل عن صفر ولا تزيد عن ما دُفع فعلاً
  double get payableDeposit {
    if (depositReceived <= 0) return 0;

    // إجمالي قيمة الأقفاص المرتجعة × سعر القفص
    final returnedValue = (openingCrates + cratesReturned) * cratePrice;

    // المبلغ المستحق = أقل قيمة بين ما دفعه العميل وقيمة الأقفاص المرتجعة
    final earned = returnedValue < depositReceived
        ? returnedValue
        : depositReceived;

    // المتبقي بعد خصم ما صُرف سابقاً
    final remaining = earned - depositPaid;

    return remaining < 0 ? 0 : remaining;
  }

  /// الرهن المستحق للعميل اللي لسه مصرفش
  /// ── معلومة منفصلة فقط تُعرض لوحدها، لا تدخل في صافي الحساب أو الربح ──
  double get unclaimedDeposit {
    if (depositReceived <= 0) return 0;

    final totalCratesValue = (openingCrates + cratesReturned) * cratePrice;

    final maxRefundable = depositReceived;

    final earned = (totalCratesValue > maxRefundable)
        ? maxRefundable
        : totalCratesValue;

    final result = earned - (openingDepositPaid + depositPaid);

    return result < 0 ? 0 : result;
  }

  // ── صافي الحساب ──
  // مبني على ديون الطماطم فقط — لا علاقة له بالرهن إطلاقاً
  // موجب = عليه فلوس (ثمن طماطم)، سالب = له رصيد (دفع زيادة)، صفر = متوازن
  double get netBalance => customerDebt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Customer && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
