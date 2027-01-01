extends RefCounted

# UI strings use the existing English source as the lookup key. Keep identifiers,
# Game Center aliases and transaction values out of the translation catalog.
const TR = {
	"PLAY":"OYNA", "SHOP":"MAĞAZA", "SKIN":"GÖRÜNÜM", "SETTINGS":"AYARLAR",
	"LANGUAGE":"DİL", "SOUND":"SES", "MUSIC":"MÜZİK", "VIBRATION":"TİTREŞİM",
	"ON":"AÇIK", "OFF":"KAPALI",
	"GAME CENTER SIGN IN":"GAME CENTER OTURUMU AÇ",
	"GAME CENTER CONNECTED":"GAME CENTER BAĞLI",
	"RESTORING":"GERİ YÜKLENİYOR", "RESTORE PURCHASES":"SATIN ALIMLARI GERİ YÜKLE",
	"RESTORE UNAVAILABLE":"GERİ YÜKLEME YAPILAMIYOR", "PURCHASES CHECKED":"SATIN ALIMLAR KONTROL EDİLDİ",
	"RESTORE FAILED":"GERİ YÜKLEME BAŞARISIZ", "RESTORE COMPLETE":"GERİ YÜKLEME TAMAMLANDI",
	"ENDLESS MODE":"SONSUZ MOD", "STORY MODE":"HİKÂYE MODU",
	"RESUME":"DEVAM ET", "CONTINUE":"DEVAM ET", "MAIN MENU":"ANA MENÜ",
	"GAME OVER":"OYUN BİTTİ", "CLEARED":"BÖLÜM TAMAMLANDI", "PLAY AGAIN":"TEKRAR OYNA",
	"MAP":"HARİTA", "BEST":"REKOR", "BACK":"GERİ", "LEVEL":"SEVİYE",
	"WATCH AD TO CONTINUE":"DEVAM ETMEK İÇİN REKLAM İZLE", "TO CONTINUE":"DEVAM ETMEK İÇİN",
	"AD INCOMPLETE OR UNAVAILABLE":"REKLAM TAMAMLANMADI VEYA YÜKLENEMEDİ",
	"LEADER BOARD":"LİDERLİK TABLOSU", "LEADERBOARD":"LİDERLİK TABLOSU",
	"ENDLESS":"SONSUZ MOD", "GLOBAL":"DÜNYA", "FRIENDS":"ARKADAŞLAR",
	"ALL TIME":"TÜM ZAMANLAR", "MONTHLY":"AYLIK", "WEEKLY":"HAFTALIK",
	"RANK":"SIRA", "PLAYER":"OYUNCU", "SCORE":"PUAN", "YOUR RANK":"SIRAN",
	"BEST SCORE":"EN YÜKSEK PUAN", "NO SCORES":"HENÜZ PUAN YOK",
	"GAME CENTER UNAVAILABLE":"GAME CENTER KULLANILAMIYOR",
	"SIGN IN TO GAME CENTER":"GAME CENTER OTURUMU AÇ", "CONNECTION ERROR":"BAĞLANTI HATASI",
	"CHARACTER":"KARAKTER", "BALL":"TOP", "EQUIP":"KUŞAN", "EQUIPPED":"KUŞANILDI",
	"NEW BALL":"YENİ TOP", "NEW CHARACTER":"YENİ KARAKTER", "UNLOCKED!":"AÇILDI!",
	"NEW BALL COLOR":"YENİ TOP RENGİ", "NORMAL BALL":"NORMAL TOP",
	"REWARD":"ÖDÜL", "ALL COLORS OWNED":"TÜM RENKLER SENDE", "COINS":"ALTIN",
	"STARTER BUNDLE":"BAŞLANGIÇ PAKETİ", "VOID BUNDLE":"VOID PAKETİ", "COLOR BUNDLE":"RENK PAKETİ",
	"5000 COINS AND HOLLOW":"5000 ALTIN VE HOLLOW",
	"THE WHITE CLOAKED TRAVELER":"BEYAZ PELERİNLİ GEZGİN",
	"100 REMAINS COINS":"100 KALINTI PARASI", "AND MAGIC CAT":"VE MAGIC CAT",
	"UNLOCK EVERY COLOR FOR":"ŞU AN SAHİP OLDUĞUN",
	"ALL BALLS YOU OWN NOW":"TOPLARIN TÜM RENKLERİNİ AÇ",
	"EXCLUDES FUTURE BALLS":"YENİ TOPLAR DAHİL DEĞİL",
	"OWNED":"ALINDI", "LOCKED":"KİLİTLİ", "COMING SOON":"YAKINDA",
	"UNAVAILABLE":"KULLANILAMIYOR", "LOADING":"YÜKLENİYOR", "WAIT":"BEKLE",
	"BUY":"SATIN AL", "CANCEL":"İPTAL", "OK":"TAMAM", "ARE YOU SURE?":"EMİN MİSİN?",
	"NOT ENOUGH FUNDS":"BAKİYE YETERSİZ", "PURCHASED":"SATIN ALINDI",
	"AVAILABLE IN SKIN":"GÖRÜNÜMDEN SEÇEBİLİRSİN", "AVAILABLE IN SHOP":"MAĞAZADAN ALABİLİRSİN",
	"YOU NEED %d COINS":"%d ALTIN GEREKİYOR", "YOU NEED %s":"%s GEREKİYOR",
	"%d COINS":"%d ALTIN", "%d REMAINS COINS":"%d KALINTI PARASI",
	"SPEND %s?":"%s HARCANSIN MI?", "SAVE FAILED":"KAYIT BAŞARISIZ", "NO COINS SPENT":"ALTIN HARCANMADI",
	"REOPEN TO RETRY":"TEKRAR DENEMEK İÇİN YENİDEN AÇ", "ITEM UNLOCKED":"İÇERİK AÇILDI",
	"STORE ERROR":"MAĞAZA HATASI", "PENDING":"BEKLEMEDE", "AWAITING APPROVAL":"ONAY BEKLENİYOR",
	"DAILY":"GÜNLÜK", "CLAIMED":"ALINDI", "WATCH AD":"REKLAM İZLE", "AD PRIVACY":"REKLAM GİZLİLİĞİ",
	"AD UNAVAILABLE":"REKLAM YÜKLENEMEDİ", "NO REWARD GRANTED":"ÖDÜL VERİLMEDİ",
	"LIMIT REACHED":"SINIRA ULAŞTIN", "TRY AGAIN LATER":"DAHA SONRA TEKRAR DENE",
	"+%d COINS  +%d REMAINS COINS":"+%d ALTIN  +%d KALINTI PARASI", "+%d REMAINS COINS":"+%d KALINTI PARASI",
	"BALL COLOR":"TOP RENGİ", "BLUE":"MAVİ", "YELLOW":"SARI", "PINK":"PEMBE",
	"PURPLE":"MOR", "GREEN":"YEŞİL", "ORANGE":"TURUNCU", "WHITE":"BEYAZ",
	"%s BALL":"%s TOP", "UNLOCK %s FOR":"%s RENGİ SADECE", "THIS BALL PATTERN ONLY":"BU TOP DESENİ İÇİN AÇ",
	"BUY THIS COLOR IN SHOP":"BU RENGİ MAĞAZADAN AL",
	"BUY OR DISCOVER LOCKED COLORS":"KİLİTLİ RENKLERİ AL VEYA KEŞFET",
	"CLEAR LEVEL %d TO UNLOCK THIS BALL":"BU TOP İÇİN %d. BÖLÜMÜ BİTİR",
	"CLEAR STORY LEVEL %d":"HİKÂYE MODUNDA %d. BÖLÜMÜ",
	"TO DISCOVER THIS BALL":"BİTİREREK BU TOPU KEŞFET",
	"THEN BUY THIS COLOR":"SONRA BU RENGİ SATIN AL",
	"UNLOCK AT LEVEL %d":"%d. BÖLÜMDE AÇILIR",
	"SKILL INFO":"YETENEK BİLGİSİ", "UPGRADE":"GELİŞTİR", "UPGRADE?":"GELİŞTİRİLSİN Mİ?",
	"UPGRADED":"GELİŞTİRİLDİ", "MAX LEVEL":"MAKSİMUM SEVİYE", "CURRENT":"ŞİMDİKİ",
	"NEXT LEVEL":"SONRAKİ SEVİYE", "NO BONUS":"BONUS YOK", "LV":"SV",
	"LEVEL %d OF %d":"SEVİYE %d / %d", "SPEND %d COINS FOR LV %d?":"%d ALTINLA SEVİYE %d OLSUN MU?",
	"GROWTH":"BÜYÜME", "CHAIN DAMAGE":"ZİNCİRLEME HASAR", "VELOCITY":"HIZ",
	"EXTENDED AIM":"UZUN NİŞAN", "DUPLICATE":"ÇOĞALTMA",
	"INCREASES BALL SIZE AND":"TOPUN BOYUTUNU VE ÇARPIŞMA", "ITS COLLISION RADIUS":"YARIÇAPINI ARTIRIR",
	"EACH HIT CAN ALSO DAMAGE":"HER VURUŞ EN YAKIN DİĞER", "THE NEAREST OTHER BLOCK":"BLOĞA DA HASAR VEREBİLİR",
	"ADDS DOTS TO THE AIM GUIDE":"NİŞAN ÇİZGİSİNE SEKME", "ALONG THE BOUNCE PATH":"YOLU BOYUNCA NOKTA EKLER",
	"INCREASES BALL SPEED":"HASARI DEĞİŞTİRMEDEN", "WITHOUT CHANGING DAMAGE":"TOPU HIZLANDIRIR",
	"EVERY 2S EACH ORIGINAL BALL":"HER ASIL TOP 2 SANİYEDE BİR", "CAN SPAWN ONE RANDOM COPY":"RASTGELE YÖNDE KOPYA ÜRETEBİLİR",
	"%sX SIZE":"%s KAT BOYUT", "%d%% CHANCE   %d DAMAGE":"%%%d ŞANS   %d HASAR",
	"+%d AIM DOTS":"+%d NİŞAN NOKTASI", "+%d%% SPEED":"+%%%d HIZ",
	"%s%% CHANCE   +1 BALL":"%%%s ŞANS   +1 TOP"
}
const STORIES_TR = {
	"void_walker":"Her şey Void'e dönüştüğünde, buna alışkın olan tek kişi oydu ve ayakta kalan tek kişi de o oldu…",
	"moth":"En zayıf ışığa bile kapılan Luma, boşluğa doğru süzülürken evinin yolunu kaybetti. Küçük güve şimdi etrafa dağılmış kıvılcımlardan birinin onu ailesine geri götürmesini umuyor…",
	"courier":"Dünyalar arasındaki yol kaybolduğunda Relay son bir posta taşıyordu. Postacı, hâlâ sonsuz boşlukta son postanın alıcısını arıyor…",
	"diver":"Bir zamanlar okyanusların en derinlerini keşfeden korkusuz Dalgıç, şimdi boşluğun sessiz derinliklerini araştırmayı kendine görev edindi. Feneri önünü zar zor aydınlatırken, o unutulmuş dünyaların parçalarını ortaya çıkarmakta başarılı olmayı biliyor.",
	"knight":"Şövalye, boşlukta kaybolan bir krallıktan geriye kalan zırhı giyiyor. Şövalye, krallığına sadık kalmaya ve halkını geri bulmaya sonsuza kadar yeminli.",
	"hollow":"Nereden geldiğini hatırlamayan bir gezgin olan Hollow, boşluğa dağılmış soluk ışıkların peşinden gider. Her adımını saklı geçmişine uzanan karanlığa atmaktadır…",
	"cat":"Sihirli Kedi, bir deste gizemli kart ve her duruma uygun bir numarayla boşlukta yolculuk eder. Sıradaki kartın üzerinde ne yazdığını kedi de dâhil olmak üzere kimse bilmez.",
	"sylva":"Sylva, unutulmuş bir ormanın son ağacından yapılmış bir yay taşıyor. Onu evine götüreceğini umarak boşlukta süzülen yaprakların izini takip ediyor.",
	"robot":"Uzak dünyalardan gelen sinyalleri toplamak için yapılan E.C.H.O., kaynağı çoktan yok olmuş bir mesajın izini hâlâ sürüyor. Robot, boşluğun sessizliğinde bir yerlerde yaratıcısının sesini yeniden duymayı umuyor…",
	"ando":"Void her şeyi yuttuğunda, milyonlarca can evrenleri birbirine bağlayan Ando Lómen'i koruyabilmek uğruna kendini feda etti. Kısmen başarılı olsalar da artık geçidin nereye açıldığını kendisi bile hatırlamıyor…",
	"knellkeeper":"Void'in alıp götürdüğü her can için kutsal bildikleri çanı çalmaya hayatını adamış müritlerden yalnızca biri…"
}

static func text(language,source):
	return TR.get(source,source) if language=="tr" else source

static func upper(language,value):
	if language=="tr": value=value.replace("i","İ").replace("ı","I")
	return value.to_upper()

static func story(language,hero,original):
	return STORIES_TR.get(hero,original) if language=="tr" else original

const BASE = {"Ç":"C","Ğ":"G","İ":"I","Ö":"O","Ş":"S","Ü":"U","Â":"A",
	"ç":"c","ğ":"g","ı":"i","ö":"o","ş":"s","ü":"u","â":"a","'":"’"}

# Accent masks in the five-column pixel grid of the two existing atlases.
const MARKS = {
	"Ç":[4,8], "Ş":[4,8], "Ğ":[17,14], "İ":[4], "Ö":[10], "Ü":[10], "Â":[4,10]
}

static func mark(g,ch,x,y,w,h,col,story_text=false):
	var letter=ch.to_upper()
	if not MARKS.has(letter): return
	var mask=MARKS[letter]
	var step=2.0 if story_text else maxf(1,round(h/8.0))
	var top=y-h*0.5
	if story_text: top=y+(4 if ch==ch.to_lower() else 0)
	var start=top-step*mask.size()-1
	if letter in ["Ç","Ş"]: start=y+14 if story_text else y+h*0.5
	for i in mask.size():
		for j in 5:
			if mask[i] & (16>>j):
				var dx=round(x+(j+0.5)*w/5.0-step/2)
				g.draw_rect(Rect2(dx,round(start)+i*step,step,step),col)
