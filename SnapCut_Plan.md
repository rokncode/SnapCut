# SnapCut — Project Plan
> تطبيق macOS خفيف لإدارة اختصارات مشفرة قابلة للبحث والنسخ السريع

---

## 1. نظرة عامة

| البند | التفاصيل |
|-------|----------|
| **الاسم** | SnapCut |
| **المنصة** | macOS 14+ (Sonoma وما بعده) |
| **Framework** | SwiftUI + AppKit (NSStatusItem) |
| **التشفير** | AES-256-GCM عبر CryptoKit |
| **التخزين** | SwiftData أو JSON مشفر محلي |
| **الوزن المستهدف** | < 5 MB |
| **الاستدعاء** | Global Hotkey (⌥Space مثلاً) |

---

## 2. المفاهيم الأساسية

### Snippet (قصاصة)
الوحدة الأساسية في التطبيق. كل snippet تحتوي على:

```
Snippet {
  id: UUID
  name: String              // اسم قصير للعرض
  description: String       // وصف للبحث
  tags: [String]            // وسوم للتصفية
  steps: [Step]             // خطوة أو أكثر
  createdAt: Date
  updatedAt: Date
}
```

### Step (خطوة)
```
Step {
  id: UUID
  order: Int
  label: String             // "Copy Command" / "Copy Password"
  content: EncryptedData    // المحتوى المشفر
  isSensitive: Bool         // هل يُخفى النص؟
  copyBehavior: CopyBehavior // .immediate / .onAction
}

enum CopyBehavior {
  case immediate            // ينسخ فوراً لما تختار الخطوة
  case onAction             // ينتظر ضغطة زر
}
```

---

## 3. هيكل المشروع

```
SnapCut/
├── App/
│   ├── SnapCutApp.swift          # Entry point + NSStatusItem setup
│   └── AppDelegate.swift         # Hotkey registration
│
├── Core/
│   ├── Crypto/
│   │   ├── CryptoService.swift   # AES-256-GCM encrypt/decrypt
│   │   ├── KeychainStore.swift   # حفظ master key في Keychain
│   │   └── VaultManager.swift    # إدارة قاعدة البيانات المشفرة
│   │
│   ├── Models/
│   │   ├── Snippet.swift
│   │   ├── Step.swift
│   │   └── SearchIndex.swift     # فهرس البحث
│   │
│   └── Services/
│       ├── ClipboardService.swift  # كتابة للـ clipboard
│       ├── SearchService.swift     # بحث fuzzy
│       └── HotkeyService.swift     # Global hotkey listener
│
├── UI/
│   ├── Search/
│   │   ├── SearchView.swift        # الواجهة الرئيسية (Spotlight-style)
│   │   ├── SearchResultRow.swift   # صف نتيجة واحدة
│   │   └── SearchViewModel.swift
│   │
│   ├── MultiStep/
│   │   ├── MultiStepOverlay.swift  # Overlay صغير للخطوات المتعددة
│   │   ├── StepIndicator.swift     # مؤشر الخطوة الحالية
│   │   └── MultiStepViewModel.swift
│   │
│   ├── Management/
│   │   ├── SnippetListView.swift   # قائمة الـ snippets
│   │   ├── SnippetEditorView.swift # إضافة / تعديل snippet
│   │   └── StepEditorView.swift    # إضافة / تعديل خطوة
│   │
│   └── Components/
│       ├── LiquidGlassCard.swift   # بطاقة بتأثير liquid glass
│       ├── GlowButton.swift        # زر بتوهج خفيف
│       └── StepBadge.swift         # شارة رقم الخطوة
│
├── Extensions/
│   ├── Color+SnapCut.swift
│   ├── View+GlassEffect.swift
│   └── String+Fuzzy.swift
│
└── Resources/
    ├── Assets.xcassets
    └── SnapCut.entitlements
```

---

## 4. تدفق المستخدم

### 4.1 الاستخدام اليومي (Happy Path)

```
[⌥Space] 
    ↓
SearchView تنبثق (مركز الشاشة، floating)
    ↓
المستخدم يكتب → fuzzy search فوري
    ↓
[↑↓] للتنقل، [Enter] للاختيار
    ↓
snippet بخطوة واحدة؟
  → ينسخ المحتوى فوراً + toast خفيف + تختفي النافذة
    ↓
snippet بخطوات متعددة؟
  → MultiStepOverlay يظهر (صغير، corner الشاشة)
  → الخطوة الأولى تُنسخ تلقائياً
  → زر "Next Step →" للخطوة الثانية
  → تتكرر حتى آخر خطوة
  → تختفي تلقائياً
```

### 4.2 إضافة Snippet جديد

```
Menu Bar Icon → "New Snippet"
    ↓
SnippetEditorView
  - Name (required)
  - Description (optional)
  - Tags (optional)
  - Steps (minimum 1)
    ↓
لكل Step:
  - Label
  - Content (مشفر عند الحفظ)
  - isSensitive toggle (يخفي النص بنقاط)
    ↓
حفظ → تشفير بـ master key → تخزين
```

---

## 5. تصميم الواجهة

### 5.1 نمط التصميم: Liquid Glass / Apple Style

```
الألوان:
  - Background: ultraThinMaterial + tint خفيف
  - Accent: systemBlue أو تخصيص
  - Text Primary: primary (يتكيف مع dark/light)
  - Text Secondary: secondary
  - Sensitive content: ••••• بخط monospace

الخطوط:
  - عناوين: SF Pro Rounded (semibold)
  - محتوى: SF Pro Text (regular)
  - كود/أوامر: SF Mono

المؤثرات:
  - blur خلفية النافذة: .ultraThinMaterial
  - حدود زجاجية: stroke(opacity: 0.2)
  - ظلال: soft shadow (radius: 20, opacity: 0.15)
  - انيميشن: spring(dampingFraction: 0.75)
```

### 5.2 SearchView (النافذة الرئيسية)

```
┌─────────────────────────────────────┐
│ 🔍  ابحث عن اختصار...              │  ← search field
├─────────────────────────────────────┤
│                                     │
│  ⚡ deploy-prod                     │  ← نتيجة محددة
│     SSH إلى سيرفر الإنتاج          │
│     2 خطوات                        │
│                                     │
│  🔑 db-password                     │
│     كلمة سر قاعدة البيانات         │
│                                     │
│  📋 git-push-all                    │
│     ...                             │
│                                     │
└─────────────────────────────────────┘
  [⌘N] جديد    [⌘,] إعدادات    [Esc] إغلاق
```

### 5.3 MultiStepOverlay (أسفل يمين الشاشة)

```
┌──────────────────────────────┐
│  deploy-prod          ●○○   │  ← اسم + مؤشر الخطوات
├──────────────────────────────┤
│  ✅ الأمر نُسخ               │
│  ssh user@prod-server        │  ← معاينة (مشفر؟ نقاط)
│                              │
│  [  الخطوة التالية →  ]     │
└──────────────────────────────┘
```

الـ `●○○` هي مؤشر الخطوات مثل page control في iOS.

### 5.4 SnippetEditorView

```
┌──────────────────────────────────────┐
│  ← إلغاء          اختصار جديد  حفظ │
├──────────────────────────────────────┤
│                                      │
│  الاسم                               │
│  ┌────────────────────────────────┐  │
│  │ deploy-prod                    │  │
│  └────────────────────────────────┘  │
│                                      │
│  الوصف                               │
│  ┌────────────────────────────────┐  │
│  │ SSH للسيرفر ثم root password   │  │
│  └────────────────────────────────┘  │
│                                      │
│  الخطوات                             │
│  ┌────────────────────────────────┐  │
│  │ 1  ssh user@prod-server  🔓    │  │
│  └────────────────────────────────┘  │
│  ┌────────────────────────────────┐  │
│  │ 2  ••••••••••••••••••   🔒    │  │  ← sensitive
│  └────────────────────────────────┘  │
│                                      │
│  [+ إضافة خطوة]                     │
└──────────────────────────────────────┘
```

---

## 6. التشفير والأمان

### 6.1 الاستراتيجية

```
Master Key
  └── مولّد عشوائياً عند أول تشغيل
  └── محفوظ في Keychain (kSecClassGenericPassword)
  └── محمي بـ biometrics اختياري (LAContext)

Encryption
  └── Algorithm: AES-256-GCM (CryptoKit → AES.GCM)
  └── كل snippet لها nonce فريد
  └── يُشفّر كل حقل محتوى (Step.content) منفصلاً
  └── الـ metadata (name, description, tags) مشفرة هي الأخرى

Storage
  └── ملف واحد: ~/Library/Application Support/SnapCut/vault.snap
  └── صيغة: JSON → encrypt → base64 → كتابة للملف
```

### 6.2 تدفق فك التشفير

```swift
// عند فتح التطبيق
KeychainStore.getMasterKey()
  ↓
VaultManager.loadVault(key:)
  ↓ decrypt
[Snippet] في الذاكرة (فك تشفير كامل)

// عند النسخ
Step.content → decrypt → ClipboardService.copy()
  ↓
مسح الـ clipboard بعد 30 ثانية (اختياري)
```

---

## 7. خوارزمية البحث

### 7.1 Fuzzy Search متعدد الحقول

```
Score = 
  name_match    × 0.5   (الأولوية القصوى)
  tag_match     × 0.3   (وسوم مطابقة)
  desc_match    × 0.2   (الوصف)

+ recency_boost × 0.1   (الأكثر استخداماً يظهر أولاً)
```

### 7.2 تقنيات البحث

- **Exact prefix**: يطابق أول حرفين → يصعد للأعلى
- **Fuzzy**: مكتبة `swift-collections` أو خوارزمية Levenshtein خفيفة
- **Pinyin/Arabic support**: النص كما هو، لا معالجة خاصة
- **Highlight**: يلوّن الأحرف المطابقة في النتيجة

---

## 8. خريطة التطوير (Milestones)

### M1 — الهيكل الأساسي (أسبوع 1-2)
- [ ] إعداد المشروع (Xcode, SwiftData)
- [ ] CryptoService + KeychainStore
- [ ] نماذج البيانات (Snippet, Step)
- [ ] VaultManager (حفظ وتحميل)
- [ ] NSStatusItem + نافذة بسيطة

### M2 — واجهة البحث (أسبوع 3-4)
- [ ] SearchView بتصميم Liquid Glass
- [ ] SearchService (fuzzy search)
- [ ] SearchResultRow مع highlight
- [ ] Global Hotkey (⌥Space)
- [ ] ClipboardService + نسخ فوري

### M3 — Multi-Step Flow (أسبوع 5)
- [ ] MultiStepOverlay
- [ ] StepIndicator animations
- [ ] Clipboard auto-clear timer

### M4 — إدارة الـ Snippets (أسبوع 6-7)
- [ ] SnippetListView
- [ ] SnippetEditorView
- [ ] StepEditorView
- [ ] Import/Export (مشفر)

### M5 — Polish & Release (أسبوع 8)
- [ ] Animations refine (spring, fade)
- [ ] Onboarding بسيط
- [ ] اختبار أمان
- [ ] App sandbox + entitlements
- [ ] TestFlight / DMG

---

## 9. التقنيات والمكتبات

| التقنية | الاستخدام |
|---------|----------|
| SwiftUI | كل الواجهات |
| CryptoKit | AES-256-GCM |
| Security.framework | Keychain access |
| AppKit (NSStatusItem) | Menu bar |
| Carbon (hotkeys) | Global shortcuts |
| SwiftData / FileManager | التخزين |
| Combine | ربط البيانات |

> **لا مكتبات خارجية** إن أمكن — للحفاظ على الوزن الخفيف والأمان.

---

## 10. اعتبارات إضافية

### الأداء
- فك التشفير يحدث مرة واحدة عند التحميل، النتائج في الذاكرة
- البحث فوري (< 10ms) لأن البيانات في الذاكرة
- النافذة تبقى جاهزة خلف الكواليس (لا تُنشأ من الصفر)

### الخصوصية
- لا شبكة، لا cloud، لا analytics
- Vault محلي فقط
- اختياري: قفل تلقائي بعد X دقيقة من الخمول

### إمكانية التوسع مستقبلاً
- مزامنة iCloud (iCloud Keychain للـ master key)
- اختصارات مخصصة لكل snippet
- تصدير/استيراد بين أجهزة
- Snippet sharing (مشفر)
