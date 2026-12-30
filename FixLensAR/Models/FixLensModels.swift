import Foundation
import SwiftData
import SwiftUI

enum UserRole: String, CaseIterable, Identifiable, Codable, Hashable {
    case homeowner = "Homeowner"
    case landlord = "Landlord"
    case propertyManager = "Property Manager"
    case maintenanceProfessional = "Maintenance Professional"
    case airbnbHost = "Airbnb Host"

    var id: String { rawValue }
}

enum PropertyType: String, CaseIterable, Identifiable, Codable, Hashable {
    case apartment = "Apartment"
    case house = "House"
    case townhouse = "Townhouse"
    case multiUnit = "Multi-unit"
    case shortTermRental = "Short-term Rental"

    var id: String { rawValue }
}

enum MaintenanceGoal: String, CaseIterable, Identifiable, Codable, Hashable {
    case reduceCallouts = "Reduce callouts"
    case extendLifespan = "Extend appliance lifespan"
    case organizeRecords = "Organize records"
    case learnRoutineCare = "Learn routine care"
    case trackPortfolio = "Track portfolio"

    var id: String { rawValue }
}

enum ApplianceType: String, CaseIterable, Identifiable, Codable, Hashable {
    case boiler = "Boiler"
    case washingMachine = "Washing Machine"
    case dishwasher = "Dishwasher"
    case fridge = "Fridge"
    case freezer = "Freezer"
    case oven = "Oven"
    case hob = "Hob"
    case radiator = "Radiator"
    case thermostat = "Thermostat"
    case hvac = "HVAC Unit"
    case waterHeater = "Water Heater"
    case electricalPanel = "Electrical Panel"
    case unknown = "Unknown Appliance"

    var id: String { rawValue }
    var displayName: String { tr(rawValue) }

    var symbolName: String {
        switch self {
        case .boiler: "flame"
        case .washingMachine: "washer"
        case .dishwasher: "water.waves"
        case .fridge: "refrigerator"
        case .freezer: "snowflake"
        case .oven: "oven"
        case .hob: "flame.circle"
        case .radiator: "heat.waves"
        case .thermostat: "thermometer.medium"
        case .hvac: "fan"
        case .waterHeater: "drop.degreesign"
        case .electricalPanel: "bolt.trianglebadge.exclamationmark"
        case .unknown: "questionmark.viewfinder"
        }
    }

    var isHighRisk: Bool {
        switch self {
        case .boiler, .hob, .waterHeater, .electricalPanel, .hvac:
            true
        default:
            false
        }
    }

    var maintenanceComponents: [String] {
        switch self {
        case .boiler:
            [tr("Pressure gauge"), tr("External controls"), tr("Vent area"), tr("Service label")]
        case .washingMachine:
            [tr("Detergent drawer"), tr("Door seal"), tr("Drain filter"), tr("Water inlet hose")]
        case .dishwasher:
            [tr("Filter basket"), tr("Spray arm"), tr("Door seal"), tr("Salt reservoir")]
        case .fridge:
            [tr("Door gasket"), tr("Condenser area"), tr("Temperature control"), tr("Drain channel")]
        case .freezer:
            [tr("Door gasket"), tr("Defrost channel"), tr("Vent area"), tr("Temperature control")]
        case .oven:
            [tr("Door seal"), tr("Interior liner"), tr("Control panel"), tr("Fan cover")]
        case .hob:
            [tr("Surface zones"), tr("Control knobs"), tr("Warning indicators"), tr("Safety shutoff area")]
        case .radiator:
            [tr("Bleed valve"), tr("Thermostatic valve"), tr("Pipe connections"), tr("Surface condition")]
        case .thermostat:
            [tr("Display"), tr("Schedule controls"), tr("Battery cover"), tr("Temperature sensor")]
        case .hvac:
            [tr("Return vent"), tr("Filter slot"), tr("Drain line"), tr("External service panel")]
        case .waterHeater:
            [tr("Temperature control"), tr("Pressure relief label"), tr("Drain valve"), tr("Service label")]
        case .electricalPanel:
            [tr("Breaker labels"), tr("Warning indicators"), tr("Panel cover"), tr("Clearance zone")]
        case .unknown:
            [tr("Visible label"), tr("Control area"), tr("Service badge"), tr("Access panel")]
        }
    }
}

enum MaintenanceDifficulty: String, CaseIterable, Identifiable, Codable, Hashable {
    case easy = "Easy"
    case moderate = "Moderate"
    case professional = "Professional"

    var id: String { rawValue }
}

enum SafetyLevel: String, Codable, Hashable {
    case normal = "Normal"
    case caution = "Caution"
    case professionalOnly = "Professional Only"
}

enum SubscriptionPlan: String, CaseIterable, Identifiable, Codable, Hashable {
    case free = "Free"
    case proMonthly = "FixLens Pro Monthly"
    case proYearly = "FixLens Pro Yearly"
    case propertyProMonthly = "Property Pro Monthly"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .free: tr("Free")
        case .proMonthly: "FixLens Pro"
        case .proYearly: "FixLens Pro Yearly"
        case .propertyProMonthly: "Property Pro"
        }
    }

    var pricePlaceholder: String {
        switch self {
        case .free: tr("Included")
        case .proMonthly, .proYearly, .propertyProMonthly: tr("Price unavailable")
        }
    }

    var subscriptionLength: String {
        switch self {
        case .free: tr("Included")
        case .proMonthly, .propertyProMonthly: tr("Monthly subscription")
        case .proYearly: tr("Yearly subscription")
        }
    }

    var features: [String] {
        switch self {
        case .free:
            [tr("Limited scans"), tr("Basic maintenance guides"), tr("Limited troubleshooting")]
        case .proMonthly, .proYearly:
            [tr("Unlimited appliance records"), tr("PDF inspection reports")]
        case .propertyProMonthly:
            [tr("Unlimited appliance records"), tr("PDF inspection reports"), tr("Group appliances by property")]
        }
    }
}

@Model
final class HomeProfile {
    @Attribute(.unique) var id: UUID
    var homeownerRoleRaw: String
    var propertyTypeRaw: String
    var applianceCount: Int
    var goalsStorage: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        homeownerRole: UserRole,
        propertyType: PropertyType,
        applianceCount: Int,
        goals: [MaintenanceGoal],
        createdAt: Date = .now
    ) {
        self.id = id
        homeownerRoleRaw = homeownerRole.rawValue
        propertyTypeRaw = propertyType.rawValue
        self.applianceCount = applianceCount
        goalsStorage = goals.map(\.rawValue).joined(separator: "|")
        self.createdAt = createdAt
    }

    var homeownerRole: UserRole {
        UserRole(rawValue: homeownerRoleRaw) ?? .homeowner
    }

    var propertyType: PropertyType {
        PropertyType(rawValue: propertyTypeRaw) ?? .house
    }

    var goals: [MaintenanceGoal] {
        goalsStorage
            .split(separator: "|")
            .compactMap { MaintenanceGoal(rawValue: String($0)) }
    }
}

@Model
final class Appliance {
    @Attribute(.unique) var id: UUID
    var applianceTypeRaw: String
    var modelPlaceholder: String
    var propertyName: String?
    var installDate: Date?
    var healthScore: Int
    var createdAt: Date
    var lastMaintenanceAt: Date?

    init(
        id: UUID = UUID(),
        applianceType: ApplianceType,
        modelPlaceholder: String,
        installDate: Date? = nil,
        healthScore: Int,
        createdAt: Date = .now,
        lastMaintenanceAt: Date? = nil
    ) {
        self.id = id
        applianceTypeRaw = applianceType.rawValue
        self.modelPlaceholder = modelPlaceholder
        self.installDate = installDate
        self.healthScore = healthScore
        self.createdAt = createdAt
        self.lastMaintenanceAt = lastMaintenanceAt
    }

    var applianceType: ApplianceType {
        get { ApplianceType(rawValue: applianceTypeRaw) ?? .unknown }
        set { applianceTypeRaw = newValue.rawValue }
    }
}

@Model
final class MaintenanceTask {
    @Attribute(.unique) var id: UUID
    var applianceId: UUID
    var title: String
    var dueDate: Date
    var completed: Bool
    var completedAt: Date?
    var category: String
    var safetyLevelRaw: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        applianceId: UUID,
        title: String,
        dueDate: Date,
        completed: Bool = false,
        completedAt: Date? = nil,
        category: String = "Routine",
        safetyLevel: SafetyLevel = .normal,
        createdAt: Date = .now
    ) {
        self.id = id
        self.applianceId = applianceId
        self.title = title
        self.dueDate = dueDate
        self.completed = completed
        self.completedAt = completedAt
        self.category = category
        safetyLevelRaw = safetyLevel.rawValue
        self.createdAt = createdAt
    }

    var safetyLevel: SafetyLevel {
        SafetyLevel(rawValue: safetyLevelRaw) ?? .normal
    }
}

@Model
final class ScanResult {
    @Attribute(.unique) var id: UUID
    var applianceId: UUID?
    var applianceTypeRaw: String
    var identifiedComponentsStorage: String
    var confidence: Double
    var createdAt: Date

    init(
        id: UUID = UUID(),
        applianceId: UUID?,
        applianceType: ApplianceType,
        identifiedComponents: [String],
        confidence: Double,
        createdAt: Date = .now
    ) {
        self.id = id
        self.applianceId = applianceId
        applianceTypeRaw = applianceType.rawValue
        identifiedComponentsStorage = identifiedComponents.joined(separator: "|")
        self.confidence = confidence
        self.createdAt = createdAt
    }

    var applianceType: ApplianceType {
        ApplianceType(rawValue: applianceTypeRaw) ?? .unknown
    }

    var identifiedComponents: [String] {
        identifiedComponentsStorage.split(separator: "|").map(String.init)
    }
}

@Model
final class ErrorCode {
    @Attribute(.unique) var id: UUID
    var code: String
    var explanation: String
    var createdAt: Date

    init(id: UUID = UUID(), code: String, explanation: String, createdAt: Date = .now) {
        self.id = id
        self.code = code
        self.explanation = explanation
        self.createdAt = createdAt
    }
}

@Model
final class VoiceTranscript {
    @Attribute(.unique) var id: UUID
    var transcript: String
    var generatedResponse: String
    var createdAt: Date

    init(id: UUID = UUID(), transcript: String, generatedResponse: String, createdAt: Date = .now) {
        self.id = id
        self.transcript = transcript
        self.generatedResponse = generatedResponse
        self.createdAt = createdAt
    }
}

@Model
final class MaintenanceReport {
    @Attribute(.unique) var id: UUID
    var applianceId: UUID?
    var reportType: String
    var generatedFilePath: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        applianceId: UUID?,
        reportType: String,
        generatedFilePath: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.applianceId = applianceId
        self.reportType = reportType
        self.generatedFilePath = generatedFilePath
        self.createdAt = createdAt
    }
}

@Model
final class SubscriptionState {
    @Attribute(.unique) var id: UUID
    var planRaw: String
    var isActive: Bool
    var renewalDate: Date?

    init(id: UUID = UUID(), plan: SubscriptionPlan, isActive: Bool, renewalDate: Date? = nil) {
        self.id = id
        planRaw = plan.rawValue
        self.isActive = isActive
        self.renewalDate = renewalDate
    }

    var plan: SubscriptionPlan {
        SubscriptionPlan(rawValue: planRaw) ?? .free
    }
}

struct InspectionCopy {
    static let translations = [
        "en": "Add appliance|Read label|Model|Appliance|Property|Inspection|Date|Save|History|Washing machine|Dishwasher|Fridge|Boiler|Other",
        "fr": "Ajouter un appareil|Lire l’étiquette|Modèle|Appareil|Logement|Inspection|Date|Enregistrer|Historique|Lave-linge|Lave-vaisselle|Réfrigérateur|Chaudière|Autre",
        "es": "Añadir aparato|Leer etiqueta|Modelo|Aparato|Vivienda|Revisión|Fecha|Guardar|Historial|Lavadora|Lavavajillas|Frigorífico|Caldera|Otro",
        "de": "Gerät hinzufügen|Etikett scannen|Modell|Gerät|Objekt|Prüfung|Datum|Speichern|Verlauf|Waschmaschine|Geschirrspüler|Kühlschrank|Heizkessel|Sonstiges",
        "it": "Aggiungi apparecchio|Leggi etichetta|Modello|Apparecchio|Immobile|Controllo|Data|Salva|Cronologia|Lavatrice|Lavastoviglie|Frigorifero|Caldaia|Altro",
        "pt": "Adicionar aparelho|Ler etiqueta|Modelo|Aparelho|Imóvel|Inspeção|Data|Guardar|Histórico|Máquina de lavar roupa|Máquina de lavar louça|Frigorífico|Caldeira|Outro",
        "pt-BR": "Adicionar aparelho|Ler etiqueta|Modelo|Aparelho|Imóvel|Inspeção|Data|Salvar|Histórico|Lavadora|Lava-louças|Geladeira|Caldeira|Outro",
        "nl": "Apparaat toevoegen|Etiket lezen|Model|Apparaat|Woning|Inspectie|Datum|Opslaan|Geschiedenis|Wasmachine|Vaatwasser|Koelkast|Cv-ketel|Anders",
        "pl": "Dodaj urządzenie|Odczytaj etykietę|Model|Urządzenie|Nieruchomość|Przegląd|Data|Zapisz|Historia|Pralka|Zmywarka|Lodówka|Kocioł|Inne",
        "ar": "إضافة جهاز|قراءة الملصق|الطراز|الجهاز|العقار|الفحص|التاريخ|حفظ|السجل|غسالة ملابس|غسالة أطباق|ثلاجة|مرجل|أخرى",
        "hi": "उपकरण जोड़ें|लेबल पढ़ें|मॉडल|उपकरण|संपत्ति|निरीक्षण|तारीख|सहेजें|इतिहास|वॉशिंग मशीन|डिशवॉशर|फ्रिज|बॉयलर|अन्य",
        "ja": "機器を追加|ラベルを読み取る|型番|機器|物件|点検|日付|保存|履歴|洗濯機|食器洗い機|冷蔵庫|ボイラー|その他",
        "ko": "기기 추가|라벨 읽기|모델|기기|건물|점검|날짜|저장|기록|세탁기|식기세척기|냉장고|보일러|기타",
        "zh": "添加设备|读取标签|型号|设备|房产|检查|日期|保存|历史记录|洗衣机|洗碗机|冰箱|锅炉|其他",
        "zh-Hant": "新增設備|讀取標籤|型號|設備|房產|檢查|日期|儲存|歷史紀錄|洗衣機|洗碗機|冰箱|鍋爐|其他",
        "tr": "Cihaz ekle|Etiketi oku|Model|Cihaz|Mülk|Kontrol|Tarih|Kaydet|Geçmiş|Çamaşır makinesi|Bulaşık makinesi|Buzdolabı|Kazan|Diğer",
        "id": "Tambah peralatan|Baca label|Model|Peralatan|Properti|Pemeriksaan|Tanggal|Simpan|Riwayat|Mesin cuci|Mesin pencuci piring|Kulkas|Ketel|Lainnya",
        "sv": "Lägg till apparat|Läs etikett|Modell|Apparat|Fastighet|Kontroll|Datum|Spara|Historik|Tvättmaskin|Diskmaskin|Kylskåp|Värmepanna|Annat",
        "ca": "Afegeix un aparell|Llegeix l’etiqueta|Model|Aparell|Immoble|Revisió|Data|Desa|Historial|Rentadora|Rentaplats|Nevera|Caldera|Altres",
        "hr": "Dodaj uređaj|Očitaj oznaku|Model|Uređaj|Nekretnina|Pregled|Datum|Spremi|Povijest|Perilica rublja|Perilica posuđa|Hladnjak|Kotao|Ostalo",
        "cs": "Přidat spotřebič|Načíst štítek|Model|Spotřebič|Nemovitost|Kontrola|Datum|Uložit|Historie|Pračka|Myčka|Lednice|Kotel|Jiné",
        "da": "Tilføj apparat|Læs mærkat|Model|Apparat|Ejendom|Eftersyn|Dato|Gem|Historik|Vaskemaskine|Opvaskemaskine|Køleskab|Fyr|Andet",
        "fi": "Lisää laite|Lue tarra|Malli|Laite|Kiinteistö|Tarkastus|Päivä|Tallenna|Historia|Pesukone|Astianpesukone|Jääkaappi|Kattila|Muu",
        "el": "Προσθήκη συσκευής|Σάρωση ετικέτας|Μοντέλο|Συσκευή|Ακίνητο|Έλεγχος|Ημερομηνία|Αποθήκευση|Ιστορικό|Πλυντήριο ρούχων|Πλυντήριο πιάτων|Ψυγείο|Λέβητας|Άλλο",
        "he": "הוספת מכשיר|קריאת תווית|דגם|מכשיר|נכס|בדיקה|תאריך|שמירה|היסטוריה|מכונת כביסה|מדיח כלים|מקרר|דוד|אחר",
        "hu": "Készülék hozzáadása|Címke olvasása|Modell|Készülék|Ingatlan|Ellenőrzés|Dátum|Mentés|Előzmények|Mosógép|Mosogatógép|Hűtőszekrény|Kazán|Egyéb",
        "ms": "Tambah peralatan|Baca label|Model|Peralatan|Hartanah|Pemeriksaan|Tarikh|Simpan|Sejarah|Mesin basuh|Mesin basuh pinggan|Peti sejuk|Dandang|Lain-lain",
        "nb": "Legg til apparat|Les etikett|Modell|Apparat|Eiendom|Kontroll|Dato|Lagre|Historikk|Vaskemaskin|Oppvaskmaskin|Kjøleskap|Varmekjele|Annet",
        "ro": "Adaugă aparat|Citește eticheta|Model|Aparat|Proprietate|Inspecție|Data|Salvează|Istoric|Mașină de spălat rufe|Mașină de spălat vase|Frigider|Centrală|Altele",
        "ru": "Добавить прибор|Считать этикетку|Модель|Прибор|Объект|Осмотр|Дата|Сохранить|История|Стиральная машина|Посудомоечная машина|Холодильник|Котёл|Другое",
        "sk": "Pridať spotrebič|Načítať štítok|Model|Spotrebič|Nehnuteľnosť|Kontrola|Dátum|Uložiť|História|Práčka|Umývačka riadu|Chladnička|Kotol|Iné",
        "sl": "Dodaj napravo|Preberi oznako|Model|Naprava|Nepremičnina|Pregled|Datum|Shrani|Zgodovina|Pralni stroj|Pomivalni stroj|Hladilnik|Kotel|Drugo",
        "th": "เพิ่มเครื่องใช้|อ่านฉลาก|รุ่น|เครื่องใช้|ที่พัก|ตรวจสอบ|วันที่|บันทึก|ประวัติ|เครื่องซักผ้า|เครื่องล้างจาน|ตู้เย็น|หม้อต้ม|อื่น ๆ",
        "uk": "Додати прилад|Зчитати етикетку|Модель|Прилад|Об’єкт|Огляд|Дата|Зберегти|Історія|Пральна машина|Посудомийна машина|Холодильник|Котел|Інше",
        "vi": "Thêm thiết bị|Đọc nhãn|Mẫu máy|Thiết bị|Nhà ở|Kiểm tra|Ngày|Lưu|Lịch sử|Máy giặt|Máy rửa bát|Tủ lạnh|Nồi hơi|Khác",
        "bn": "যন্ত্র যোগ করুন|লেবেল পড়ুন|মডেল|যন্ত্র|সম্পত্তি|পরিদর্শন|তারিখ|সংরক্ষণ|ইতিহাস|ওয়াশিং মেশিন|ডিশওয়াশার|ফ্রিজ|বয়লার|অন্যান্য",
        "gu": "ઉપકરણ ઉમેરો|લેબલ વાંચો|મોડેલ|ઉપકરણ|મિલકત|તપાસ|તારીખ|સાચવો|ઇતિહાસ|વોશિંગ મશીન|ડિશવોશર|ફ્રિજ|બોઇલર|અન્ય",
        "kn": "ಉಪಕರಣ ಸೇರಿಸಿ|ಲೇಬಲ್ ಓದಿ|ಮಾದರಿ|ಉಪಕರಣ|ಆಸ್ತಿ|ಪರಿಶೀಲನೆ|ದಿನಾಂಕ|ಉಳಿಸಿ|ಇತಿಹಾಸ|ವಾಷಿಂಗ್ ಮೆಷಿನ್|ಡಿಶ್‌ವಾಶರ್|ಫ್ರಿಜ್|ಬಾಯ್ಲರ್|ಇತರೆ",
        "ml": "ഉപകരണം ചേർക്കുക|ലേബൽ വായിക്കുക|മോഡൽ|ഉപകരണം|വസ്തു|പരിശോധന|തീയതി|സംരക്ഷിക്കുക|ചരിത്രം|വാഷിംഗ് മെഷീൻ|ഡിഷ്‌വാഷർ|ഫ്രിഡ്ജ്|ബോയിലർ|മറ്റുള്ളവ",
        "mr": "उपकरण जोडा|लेबल वाचा|मॉडेल|उपकरण|मालमत्ता|तपासणी|तारीख|जतन करा|इतिहास|वॉशिंग मशीन|डिशवॉशर|फ्रिज|बॉयलर|इतर",
        "or": "ଉପକରଣ ଯୋଡ଼ନ୍ତୁ|ଲେବଲ୍ ପଢ଼ନ୍ତୁ|ମଡେଲ୍|ଉପକରଣ|ସମ୍ପତ୍ତି|ଯାଞ୍ଚ|ତାରିଖ|ସଞ୍ଚୟ|ଇତିହାସ|ୱାଶିଂ ମେସିନ୍|ଡିଶୱାଶର୍|ଫ୍ରିଜ୍|ବଏଲର୍|ଅନ୍ୟ",
        "pa": "ਉਪਕਰਣ ਜੋੜੋ|ਲੇਬਲ ਪੜ੍ਹੋ|ਮਾਡਲ|ਉਪਕਰਣ|ਜਾਇਦਾਦ|ਜਾਂਚ|ਤਾਰੀਖ|ਸੰਭਾਲੋ|ਇਤਿਹਾਸ|ਵਾਸ਼ਿੰਗ ਮਸ਼ੀਨ|ਡਿਸ਼ਵਾਸ਼ਰ|ਫਰਿੱਜ|ਬਾਇਲਰ|ਹੋਰ",
        "ta": "சாதனம் சேர்க்கவும்|லேபிளைப் படிக்கவும்|மாதிரி|சாதனம்|சொத்து|ஆய்வு|தேதி|சேமி|வரலாறு|சலவை இயந்திரம்|பாத்திரம் கழுவும் இயந்திரம்|குளிர்சாதனப் பெட்டி|கொதிகலன்|மற்றவை",
        "te": "పరికరం జోడించండి|లేబుల్ చదవండి|మోడల్|పరికరం|ఆస్తి|తనిఖీ|తేదీ|సేవ్ చేయండి|చరిత్ర|వాషింగ్ మెషీన్|డిష్‌వాషర్|ఫ్రిజ్|బాయిలర్|ఇతరాలు",
        "ur": "آلہ شامل کریں|لیبل پڑھیں|ماڈل|آلہ|جائیداد|معائنہ|تاریخ|محفوظ کریں|تاریخچہ|واشنگ مشین|ڈش واشر|فریج|بوائلر|دیگر",
    ]
    static let headlines = [
        "en": "Track appliance checks",
        "fr": "Suivez vos appareils",
        "es": "Revisa tus electrodomésticos",
        "de": "Geräteprüfungen planen",
        "it": "Pianifica i controlli",
        "pt": "Planeie as inspeções",
        "pt-BR": "Agende suas inspeções",
        "nl": "Plan apparaatcontroles",
        "pl": "Zaplanuj przegląd sprzętu",
        "ar": "خطّط لفحص أجهزتك",
        "hi": "उपकरण की जाँच तय करें",
        "ja": "家電の点検日を管理",
        "ko": "가전제품 점검 일정 관리",
        "zh": "安排家电检查",
        "zh-Hant": "安排家電檢查",
        "tr": "Cihaz kontrolünü planla",
        "id": "Jadwalkan pemeriksaan",
        "sv": "Planera nästa kontroll",
        "ca": "Planifica les revisions",
        "hr": "Planirajte pregled uređaja",
        "cs": "Naplánujte kontrolu",
        "da": "Planlæg næste eftersyn",
        "fi": "Ajoita laitteen tarkastus",
        "el": "Ορίστε τον επόμενο έλεγχο",
        "he": "תכנון בדיקת מכשירים",
        "hu": "Tervezze meg az ellenőrzést",
        "ms": "Jadualkan pemeriksaan",
        "nb": "Planlegg neste kontroll",
        "ro": "Planifică inspecția",
        "ru": "Запланируйте осмотр техники",
        "sk": "Naplánujte kontrolu",
        "sl": "Načrtujte pregled naprave",
        "th": "วางแผนตรวจเครื่องใช้",
        "uk": "Заплануйте огляд техніки",
        "vi": "Lên lịch kiểm tra thiết bị",
        "bn": "যন্ত্র পরীক্ষার দিন ঠিক করুন",
        "gu": "તપાસનું આયોજન કરો",
        "kn": "ತಪಾಸಣೆ ನಿಗದಿಪಡಿಸಿ",
        "ml": "പരിശോധന നിശ്ചയിക്കുക",
        "mr": "तपासणी ठरवा",
        "or": "ଯାଞ୍ଚ ଯୋଜନା କରନ୍ତୁ",
        "pa": "ਜਾਂਚ ਦੀ ਤਾਰੀਖ ਚੁਣੋ",
        "ta": "ஆய்வைத் திட்டமிடுங்கள்",
        "te": "తనిఖీని ప్లాన్ చేయండి",
        "ur": "معائنے کی تاریخ طے کریں",
    ]
    let headline: String
    let words: [String]
    init(_ locale: Locale) {
        let code = locale.language.languageCode?.identifier ?? "en"
        var key = code == "no" ? "nb" : code
        if code == "zh", locale.language.script?.identifier == "Hant" { key = "zh-Hant" }
        if code == "pt", locale.region?.identifier == "BR" { key = "pt-BR" }
        headline = Self.headlines[key] ?? Self.headlines["en"]!
        words = (Self.translations[key] ?? Self.translations["en"]!).components(separatedBy: "|")
    }
    var add: String { words[0] }
    var scan: String { words[1] }
    var model: String { words[2] }
    var device: String { words[3] }
    var site: String { words[4] }
    var check: String { words[5] }
    var date: String { words[6] }
    var save: String { words[7] }
    var history: String { words[8] }
    var washer: String { words[9] }
    var dishwasher: String { words[10] }
    var fridge: String { words[11] }
    var boiler: String { words[12] }
    var other: String { words[13] }
    func name(_ type: ApplianceType) -> String {
        switch type {
        case .washingMachine: washer
        case .dishwasher: dishwasher
        case .fridge: fridge
        case .boiler: boiler
        case .unknown: "—"
        default: type.displayName
        }
    }

    func suggest(_ value: String) -> ApplianceType? {
        if let exact = ApplianceType.allCases.first(where: {
            $0 != .unknown && value.localizedCaseInsensitiveCompare(name($0)) == .orderedSame
        }) { return exact }
        let matches = ApplianceType.allCases.filter { type in
            type != .unknown && [name(type), type.displayName].contains { term in
                let pattern = "(?<![\\p{L}])" + NSRegularExpression.escapedPattern(for: term) + "(?![\\p{L}])"
                return value.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
            }
        }
        return matches.count == 1 ? matches.first : nil
    }
}
