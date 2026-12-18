## EventRoom — Formular 27B/6 / MeatCorp-Angebot
## Erscheint nach Victory Screen (Inter-Arena).
## EVENT QUIZ: Drei Corporate-Speak Multiple-Choice-Fragen.
##   Belohnung: 3/3 → +30% HP | 2/3 → +10% HP | 1/3 → nichts | 0/3 → -15 Scrap
## EVENT ANGEBOT: MeatCorp-Deal mit Risk/Reward-Entscheidung (30% Chance).
extends Control

const JETBRAINS_FONT := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const ORBITRON_FONT := preload("res://assets/fonts/orbitron_bold.woff2")
const SILKSCREEN_FONT := preload("res://assets/fonts/silkscreen_regular.ttf")
const ACCENT_CYAN := Color(0.051, 0.910, 0.961, 1.0)
const FORMULAR_COLOR := Color(0.388, 1.0, 0.949, 1.0)

enum EventType { QUIZ, ANGEBOT }
var _event_type: EventType = EventType.QUIZ

## MeatCorp-Angebot-Pool: Jedes Angebot hat title, flavor, 3 choices mit Effekten.
## effect_type: "hp_fraction" (addiert auf hp_fraction_on_exit) | "scrap" (emits scrap_gained)
const ANGEBOT_POOL: Array[Dictionary] = [
	{
		"title": "SONDERANGEBOT DES MONATS",
		"flavor": "ihr direkter vorgesetzter moechte ihnen ein angebot\nmachen. sie koennen ablehnen. theoretisch.",
		"choices": [
			{
				"text": "a)  bonus-auszahlung (scrap +60, hp -20%)",
				"effects": [{"type": "scrap", "amount": 60}, {"type": "hp_fraction", "amount": -0.20}],
				"result": "// vertrag unterzeichnet\n+60 scrap gutgeschrieben. gesundheitsleistungen angepasst.\nvielen dank fuer ihren einsatz."
			},
			{
				"text": "b)  notfallreserve aktivieren (hp +40%, scrap -40)",
				"effects": [{"type": "hp_fraction", "amount": 0.40}, {"type": "scrap", "amount": -40}],
				"result": "// medizinische massnahme genehmigt\n+40% hp wiederhergestellt. kosten: 40 scrap.\nquittung in dreifacher ausfertigung."
			},
			{
				"text": "c)  angebot ablehnen (kein effekt)",
				"effects": [],
				"result": "// antrag abgelehnt\nkeine massnahmen ergriffen. ihr verlust wird zur kenntnis genommen.\nmeatcorp dankt fuer ihre mitarbeit."
			},
		]
	},
	{
		"title": "RESTRUKTURIERUNGSMASSNAHME PARAGRAPH 7B",
		"flavor": "die abteilung personalwesen hat ihre akte geprueft.\nsie erhalten folgende optionen zur sofortigen umsetzung:",
		"choices": [
			{
				"text": "a)  intensiv-schulung (scrap +30, hp -15%)",
				"effects": [{"type": "scrap", "amount": 30}, {"type": "hp_fraction", "amount": -0.15}],
				"result": "// schulung abgeschlossen\n30 scrap praemie. gesundheitsrisiken akzeptiert.\nzeugnis folgt per post in 4-6 wochen."
			},
			{
				"text": "b)  sofortige heilmassnahme (hp +25%, scrap -30)",
				"effects": [{"type": "hp_fraction", "amount": 0.25}, {"type": "scrap", "amount": -30}],
				"result": "// medizinische sondermassnahme\n+25% hp wiederhergestellt. 30 scrap abgebucht.\nkrankenschein wird nicht ausgestellt."
			},
			{
				"text": "c)  widerspruch einlegen (kein effekt)",
				"effects": [],
				"result": "// widerspruch registriert\nwird in 6-8 wochen bearbeitet. bearbeitungszeit: unbegrenzt.\nvielen dank fuer ihr vertrauen."
			},
		]
	},
	{
		"title": "MEATCORP PRAEMIENPROGRAMM",
		"flavor": "herzlichen glueckwunsch! sie wurden als mitarbeiter des\nquartals nominiert. waehlen sie ihre praemie:",
		"choices": [
			{
				"text": "a)  bonus-ausschuettung (scrap +80, hp -20%)",
				"effects": [{"type": "scrap", "amount": 80}, {"type": "hp_fraction", "amount": -0.20}],
				"result": "// praemie ausgezahlt\n80 scrap praemie erhalten. gesundheitsleistungen wurden angepasst.\nzertifikat: mitarbeiter des quartals."
			},
			{
				"text": "b)  erholungsurlaub (hp voll, scrap -50)",
				"effects": [{"type": "hp_fraction", "amount": 1.0}, {"type": "scrap", "amount": -50}],
				"result": "// urlaub genehmigt\nvoll erholt. erholung hat ihren preis: 50 scrap.\nnaechster urlaub frueuestens in 3 jahren."
			},
			{
				"text": "c)  praemie ablehnen (scrap +20, ehrenurkunde)",
				"effects": [{"type": "scrap", "amount": 20}],
				"result": "// selbstlos gehandelt\n20 scrap spendenquittung erhalten. ehrenurkunde wird gerahmt.\nmeatcorp ist stolz auf sie."
			},
		]
	},
	{
		"title": "ARBEITSSICHERHEITS-PROTOKOLL Z-9",
		"flavor": "ein arbeitsunfall wurde gemeldet. als direkt betroffene\nperson haben sie folgende optionen:",
		"choices": [
			{
				"text": "a)  eigenverantwortliche behandlung (hp +40%, scrap -20)",
				"effects": [{"type": "hp_fraction", "amount": 0.40}, {"type": "scrap", "amount": -20}],
				"result": "// eigenverantwortung gelebt\n+40% hp wiederhergestellt. 20 scrap selbstbeteiligung.\nmeldung: arbeitsunfall nicht aktenkundig."
			},
			{
				"text": "b)  schadensersatz beantragen (scrap +100, hp -35%)",
				"effects": [{"type": "scrap", "amount": 100}, {"type": "hp_fraction", "amount": -0.35}],
				"result": "// schadensersatz genehmigt\n100 scrap erstattet. dauerhafte einschraenkungen vermerkt.\nwillkommen im system."
			},
			{
				"text": "c)  alles ignorieren (kein effekt)",
				"effects": [],
				"result": "// protokoll archiviert\nkeine massnahmen. kein stress. kein fortschritt.\nmeatcorp respektiert ihre entscheidung. wenig."
			},
		]
	},
	{
		"title": "TEAMBUILDING-PROTOKOLL B-12",
		"flavor": "abteilungsleitung hat ein obligatorisches teambuilding\nevent angesetzt. teilnahme ist 'freiwillig'.",
		"choices": [
			{
				"text": "a)  aktiv teilnehmen (hp +20%, scrap -15)",
				"effects": [{"type": "hp_fraction", "amount": 0.20}, {"type": "scrap", "amount": -15}],
				"result": "// teamgeist gelebt\n+20% hp durch freudige ertuechtigung. 15 scrap fuer verpflegung.\nbewertung: motiviert und teamfaehig."
			},
			{
				"text": "b)  hintergrund-modus (scrap +25, hp -10%)",
				"effects": [{"type": "scrap", "amount": 25}, {"type": "hp_fraction", "amount": -0.10}],
				"result": "// teilnahme vermerkt\n25 scrap praesenzpauschale. ernaehrungszustand verschlechtert.\nbewertung: anwesend. bedingt teamfaehig."
			},
			{
				"text": "c)  krankmeldung einreichen (kein effekt)",
				"effects": [],
				"result": "// abwesenheitsnotiz gespeichert\nkrank. kein effekt. kein teamgeist.\nbewertung: individualist. akte vermerkt."
			},
		]
	},
	{
		"title": "JAEHRLICHE LEISTUNGSBEURTEILUNG",
		"flavor": "ihr vorgesetzter ueberreicht ihnen den beurteilungsbogen.\njedes feld ist bereits ausgefuellt. sie duerfen unterschreiben.",
		"choices": [
			{
				"text": "a)  unterschreiben ohne lesen (scrap +40)",
				"effects": [{"type": "scrap", "amount": 40}],
				"result": "// beurteilung abgeschlossen\n40 scrap praemie fuer widerstandslosigkeit.\nbewertung: kooperativ. vorbildlich. ersetzbar."
			},
			{
				"text": "b)  einspruch erheben (hp +30%, scrap -20)",
				"effects": [{"type": "hp_fraction", "amount": 0.30}, {"type": "scrap", "amount": -20}],
				"result": "// widerspruchsverfahren eroeffnet\n30% hp durch stressabbau. 20 scrap rechtskosten.\nbewertung: schwierig. akte um 3 seiten erweitert."
			},
			{
				"text": "c)  formular verlieren (kein effekt)",
				"effects": [],
				"result": "// formular nicht auffindbar\nbeurteilung auf naechstes quartal verschoben.\nbewertung: unbewertet. gluecklicherweise."
			},
		]
	},
	{
		"title": "NOTFALL-BUDGETKUERZUNG ZIRKULAR 9.4",
		"flavor": "aus unvorhergesehenen gruenden wurde das abteilungsbudget\nsofort um 40% gekuerzt. folgende optionen:",
		"choices": [
			{
				"text": "a)  eigeninitiative zeigen (scrap +70, hp -30%)",
				"effects": [{"type": "scrap", "amount": 70}, {"type": "hp_fraction", "amount": -0.30}],
				"result": "// eigeninitiative protokolliert\n70 scrap durch interne umstrukturierung. gesundheitskosten umgebucht.\nbewertung: heldenhaft. im guten sinne."
			},
			{
				"text": "b)  weitermachen wie bisher (hp -10%)",
				"effects": [{"type": "hp_fraction", "amount": -0.10}],
				"result": "// status quo beibehalten\n-10% hp durch erhoehte arbeitsbelastung. budget bleibt ungeklaert.\nbewertung: bestaendig. unveraenderlich."
			},
			{
				"text": "c)  urlaub beantragen (kein effekt)",
				"effects": [],
				"result": "// urlaubsantrag abgelehnt\nkein effekt. kein budget. kein urlaub.\nbewertung: optimistisch. naiv."
			},
		]
	},
	{
		"title": "DATENSCHUTZ-AUDIT FORMULAR DS-9",
		"flavor": "die compliance-abteilung prueft ihre datenschutzkonformitaet.\naktion erforderlich. sofort.",
		"choices": [
			{
				"text": "a)  vollstaendig kooperieren (hp +15%, scrap +20)",
				"effects": [{"type": "hp_fraction", "amount": 0.15}, {"type": "scrap", "amount": 20}],
				"result": "// compliance bestaetigt\n+15% hp wellness-praemie. 20 scrap datenschutz-bonus.\nbewertung: vorbildlich konform. daten: geloescht."
			},
			{
				"text": "b)  teilweise kooperieren (scrap -10, hp -10%)",
				"effects": [{"type": "scrap", "amount": -10}, {"type": "hp_fraction", "amount": -0.10}],
				"result": "// teilkonformitaet festgestellt\n10 scrap bussgeld. -10% hp durch stresspruefung.\nbewertung: verbesserungswuerdig. akte ergaenzt."
			},
			{
				"text": "c)  daten restlos loeschen (kein effekt)",
				"effects": [],
				"result": "// loeschprotokoll abgeschlossen\nalles geloescht. auch die praemien-akte. kein effekt.\nbewertung: gruendlich. zu gruendlich."
			},
		]
	},
	{
		"title": "DEFEKTER GETRAENKEAUTOMAT — TICKET #4891",
		"flavor": "der automat blinkt seit stunden. post-it:\n'defekt — getraenke fallen manchmal nach oben.\nfacilities wurde informiert (status: offen seit 2019).'",
		"choices": [
			{
				"text": "a)  kaffee kaufen (hp +30%, scrap -5)",
				"effects": [{"type": "hp_fraction", "amount": 0.30}, {"type": "scrap", "amount": -5}],
				"result": "// kaffee ausgegeben\n+30% hp durch koffein-infusion. 5 scrap muenzgeld.\nbewertung: cafein-spiegel: optimal."
			},
			{
				"text": "b)  automaten ruetteln (hp -15%, scrap +35)",
				"effects": [{"type": "hp_fraction", "amount": -0.15}, {"type": "scrap", "amount": 35}],
				"result": "// mechanische einwirkung registriert\n-15% hp durch klemm-unfall. diverses kleingeld rausgerollt: +35 scrap.\nbewertung: nicht empfohlen. effektiv."
			},
			{
				"text": "c)  weiterziehen (kein effekt)",
				"effects": [],
				"result": "// ticket #4891 bleibt ungeklaert\nkein eingriff. kein kaffee. kein schaden.\nbewertung: vernuenftig. trocken."
			},
		]
	},
	{
		"title": "FAHRSTUHLSTILLSTAND ETAGE 7",
		"flavor": "der fahrstuhl bleibt stecken. lautsprecher:\n'bitte haben sie geduld. geschaetzte wartezeit:\nzwischen 4 minuten und der aufloesung ihres arbeitsvertrags.'",
		"choices": [
			{
				"text": "a)  warten und meditieren (hp +35%)",
				"effects": [{"type": "hp_fraction", "amount": 0.35}],
				"result": "// wartezeit: 47 minuten\nhp +35% durch erzwungene pause.\nnachster raum: uebersprungen. zeit: nicht erstattet."
			},
			{
				"text": "b)  notknopf druecken (hp -15%, scrap +50)",
				"effects": [{"type": "hp_fraction", "amount": -0.15}, {"type": "scrap", "amount": 50}],
				"result": "// sicherheitsdienst alarmiert\n-15% hp durch handgreiflichkeiten. 50 scrap gefunden.\nbewertung: sicherheitsprotokoll verletzt. lebend."
			},
			{
				"text": "c)  durch die decke klettern (hp -25%, scrap +80)",
				"effects": [{"type": "hp_fraction", "amount": -0.25}, {"type": "scrap", "amount": 80}],
				"result": "// eigeninitiativer aufstieg\n-25% hp durch kletternachwirkungen. 80 scrap aus dem schacht.\nbewertung: kreativ. verletzt. erfolgreich."
			},
		]
	},
	{
		"title": "KANTINE — MITTAGSPAUSE 12:00-12:15 UHR",
		"flavor": "menue heute: 'fleischaehnliches erzeugnis an sosse (art: braun)'\noder 'salat (recycelt, 3. iteration)'.\nschild: 'laecheln ist pflicht. trinkgeld wird protokolliert.'",
		"choices": [
			{
				"text": "a)  fleischgericht bestellen (hp +40%, scrap -8)",
				"effects": [{"type": "hp_fraction", "amount": 0.40}, {"type": "scrap", "amount": -8}],
				"result": "// fleischaehnliches erzeugnis konsumiert\nhp +40% durch nahrhaftes erzeugnis. 8 scrap kantinenbeitrag.\nbewertung: nahrungsaufnahme protokolliert."
			},
			{
				"text": "b)  recycling-salat (hp +15%)",
				"effects": [{"type": "hp_fraction", "amount": 0.15}],
				"result": "// salat (3. iteration) konsumiert\n+15% hp durch gruen-substanz. kostenlos.\nbewertung: nachhaltig. wenig befriedigend."
			},
			{
				"text": "c)  aus der kantine stehlen (hp +20%, scrap +15)",
				"effects": [{"type": "hp_fraction", "amount": 0.20}, {"type": "scrap", "amount": 15}],
				"result": "// entnahme ohne quittung\n+20% hp und 15 scrap mitgenommen.\nbewertung: kameraaufzeichnung gesichert. akte +2 seiten."
			},
		]
	},
]

const QUESTION_POOL: Array[Dictionary] = [
	{
		"text": "Paragraph 3, Unterpunkt 7b verlangt die Einreichung\nvon Formular 27B/6 in:",
		"answers": ["Dreifacher Ausfertigung", "Einfacher Ausfertigung", "Digital per E-Mail"],
		"correct": 0
	},
	{
		"text": "Bei Ueberstunden ueber 10 Stunden pro Woche ist\nverpflichtend einzureichen:",
		"answers": [
			"Antrag auf Ueberstundengenehmigung (Form. 14a)",
			"Nichts — Ueberstunden sind selbstverstaendlich",
			"Kuendigungsschreiben (Form. 99z)"
		],
		"correct": 0
	},
	{
		"text": "Der korrekte Dienstweg fuer Beschwerden\nueber Vorgesetzte lautet:",
		"answers": [
			"Direkt beim Vorgesetzten",
			"Beim Vorgesetzten des Vorgesetzten des Vorgesetzten",
			"HR-Abteilung Formular 99c, in dreifacher Ausfertigung"
		],
		"correct": 1
	},
	{
		"text": "Das Mittagessen in der Kantine ist laut Betriebsvereinbarung\nnur erlaubt:",
		"answers": [
			"Waehrend der Mittagspause (12:00-12:15 Uhr)",
			"Jederzeit — der Mitarbeiter ist muendig",
			"Nach vorheriger schriftlicher Genehmigung durch HR"
		],
		"correct": 0
	},
	{
		"text": "Kaffee aus der Gemeinschaftskueche darf nur entnommen werden,\nwenn:",
		"answers": [
			"Man selbst Kaffeepulver eingeworfen hat (Form. K-3)",
			"Der direkte Vorgesetzte anwesend ist",
			"Es sich um entkoffeinierten Kaffee handelt"
		],
		"correct": 0
	},
	{
		"text": "Laut Paragraph 12 der Arbeitsordnung ist das Tragen\nvon Freizeitkleidung:",
		"answers": [
			"Verboten, ausser an ausgewiesenen Casual Fridays (Form. 8c)",
			"Erlaubt, sofern kein Kundenkontakt besteht",
			"Grundsaetzlich gestattet"
		],
		"correct": 0
	},
	{
		"text": "Bei einem Brand im Buero ist zunaechst:",
		"answers": [
			"Das laufende Tagesprotokoll zu sichern (Form. B-7)",
			"Die Feuertreppe zu benutzen",
			"Der Vorgesetzte per Formular 911a zu benachrichtigen"
		],
		"correct": 1
	},
	{
		"text": "Dienstreisen unter 5 km Entfernung werden abgerechnet\nmit:",
		"answers": [
			"Kilometerpauschale Formular DR-3, genehmigt durch drei Abteilungsleiter",
			"Gar nicht — das ist kein Dienstweg",
			"OEPNV-Ticket, eingereicht bis spaetestens uebernaechstem Quartal"
		],
		"correct": 0
	},
	{
		"text": "Ein Stift aus dem Buromaterial-Lager darf entnommen werden,\nwenn:",
		"answers": [
			"Der alte Stift nachweislich leer ist (Nachweis: Form. S-1b)",
			"Man gerade einen Stift benoetigt",
			"Die Materialverwalterin anwesend und guter Stimmung ist"
		],
		"correct": 0
	},
	{
		"text": "Krankmeldungen sind laut Arbeitsvertrag einzureichen:",
		"answers": [
			"Telefonisch vor 8:00 Uhr und schriftlich bis 9:00 Uhr per Fax",
			"Per E-Mail nach Genesung",
			"Gar nicht — Krankheit ist keine Entschuldigung"
		],
		"correct": 0
	},
	{
		"text": "Laut Datenschutzrichtlinie DP-7 muss das Dienstpasswort\ngewechselt werden alle:",
		"answers": [
			"30 Tage — Wechsel per Form. IT-2b, in dreifacher Ausfertigung",
			"6 Monate — reicht voellig aus",
			"Passwortaenderungen sind optional"
		],
		"correct": 0
	},
	{
		"text": "Bei Verlust des Dienstausweises ist unverzueglich\neinzureichen:",
		"answers": [
			"Verlustmeldung Form. DA-1 + Personalausweis-Kopie + Unschulderklaerung",
			"Muendliche Meldung beim Pfoertner genuegt",
			"Nichts — neue Ausweise werden automatisch ausgestellt"
		],
		"correct": 0
	},
	{
		"text": "Ein Telefongespraech mit Kundenbezug darf laut\nKommunikationsprotokoll K-4 gefuehrt werden:",
		"answers": [
			"Nur nach vorheriger schriftlicher Genehmigung (Form. K-4a)",
			"Jederzeit waehrend der Arbeitszeit",
			"Nur im eigens genehmigten Telefon-Booth"
		],
		"correct": 0
	},
	{
		"text": "Mehrarbeit waehrend der Nachtschicht (22-06 Uhr)\nwird abgerechnet mit:",
		"answers": [
			"Formular NS-2b, genehmigt durch zwei Abteilungsleiter und den Betriebsarzt",
			"150% Zuschlag — automatisch",
			"Gar nicht — Nachtarbeit gilt als freiwillig"
		],
		"correct": 0
	},
	{
		"text": "MeatCorp-interne E-Mails muessen gemaess Protokoll K-9\narchiviert werden fuer:",
		"answers": [
			"7 Jahre in dreifacher Sicherungskopie (Form. KP-7)",
			"1 Jahr — laenger ist nicht notwendig",
			"Emails loeschen sich automatisch nach 30 Tagen"
		],
		"correct": 0
	},
	{
		"text": "Ein Urlaubsantrag muss laut Betriebsvereinbarung BV-14\nfristgerecht eingereicht werden:",
		"answers": [
			"6 Wochen vor Urlaubsbeginn, Form. UR-3 in dreifacher Ausfertigung",
			"2 Wochen vorher per E-Mail genuegt",
			"Spontanurlaub ist grundsaetzlich erlaubt"
		],
		"correct": 0
	},
	{
		"text": "Bei einer Druckerstoerung ist gemaess IT-Protokoll\nzunaechst zu tun:",
		"answers": [
			"Serviceticket ITS-1b einreichen, Drucker nicht beruehren",
			"Papierstau manuell beheben und weitermachen",
			"Den Drucker neu starten — dreimal"
		],
		"correct": 0
	},
	{
		"text": "Besprechungsprotokolle sind laut Standard BP-6\nspätestens einzureichen:",
		"answers": [
			"Innerhalb von 48h, gegengezeichnet von allen Teilnehmern (Form. BP-6a)",
			"Erst bei Bedarf",
			"Protokolle sind optional"
		],
		"correct": 0
	},
	{
		"text": "Spesenabrechnungen fuer Dienstreisen sind einzureichen\nbis spaetestens:",
		"answers": [
			"Innerhalb von 14 Tagen nach Rueckkehr, Belege im Original (Form. SR-2)",
			"Am Monatsende genuegt",
			"Spesen werden automatisch erstattet"
		],
		"correct": 0
	},
	{
		"text": "Die zulaessige Buerotemperatur liegt laut\nArbeitssstaettenverordnung §3 bei:",
		"answers": [
			"Zwischen 20-22 Grad — Abweichung via Form. T-3b meldepflichtig",
			"Das regelt der Markt",
			"Temperatur ist Ansichtssache"
		],
		"correct": 0
	},
	{
		"text": "Datensicherungen sind laut IT-Richtlinie ITR-5\ndurchzufuehren:",
		"answers": [
			"Taeglich automatisch + wöchentlich manuell verifiziert (Form. DSV-1)",
			"Bei Bedarf, wenn man daran denkt",
			"Backups verlangsamen das System — daher nie"
		],
		"correct": 0
	},
]

var _active_questions: Array[Dictionary] = []
var _active_question_indices: Array[int] = []
var _correct_count: int = 0
var _current_question: int = 0
var _typewriter_timer: Timer
var _typewriter_full_text: String = ""
var _typewriter_pos: int = 0

## Angebot-Event State
var _active_angebot: Dictionary = {}
var _active_angebot_index: int = -1
var _leaving: bool = false
var _choice_buttons_mode: int = -1  ## -1=unbound, 0=quiz, 1=angebot

@onready var title_label: Label = %TitleLabel
@onready var flavor_label: Label = %FlavorLabel
@onready var question_label: Label = %QuestionLabel
@onready var btn_a: Button = %BtnA
@onready var btn_b: Button = %BtnB
@onready var btn_c: Button = %BtnC
@onready var answer_container: VBoxContainer = %AnswerContainer
@onready var result_label: Label = %ResultLabel
@onready var weiter_button: Button = %WeiterButton


func _is_coop_client() -> bool:
	return CoopManager != null and CoopManager.is_coop() and not CoopManager.is_host()


func _is_coop_host() -> bool:
	return CoopManager != null and CoopManager.is_coop() and CoopManager.is_host()


func _has_connected_peer() -> bool:
	return multiplayer != null and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if GameManager:
		GameManager.set_state(GameManager.GameState.EVENT_ROOM)
	result_label.visible = false
	weiter_button.visible = false
	_apply_fonts()
	_apply_button_styles()
	_typewriter_timer = Timer.new()
	_typewriter_timer.wait_time = 0.03
	_typewriter_timer.timeout.connect(_typewriter_tick)
	add_child(_typewriter_timer)
	weiter_button.pressed.connect(_on_weiter_pressed)
	if _is_coop_client():
		# Client wartet auf Host-Event-Auswahl, damit Fragen/Angebot und Belohnungen synchron bleiben.
		answer_container.visible = false
		_set_buttons_disabled(true)
		weiter_button.disabled = true
		weiter_button.text = "// warte auf host..."
		_start_typewriter(question_label, "// warte auf host-formular...")
		return
	# 30% Chance auf MeatCorp-Angebot statt Quiz
	if randf() < 0.30:
		_event_type = EventType.ANGEBOT
		_start_angebot_event(randi() % ANGEBOT_POOL.size())
		if _is_coop_host():
			call_deferred("_broadcast_coop_event_state")
	else:
		_event_type = EventType.QUIZ
		_pick_questions()
		_bind_choice_buttons(EventType.QUIZ)
		_show_question(_current_question)
		if _is_coop_host():
			call_deferred("_broadcast_coop_event_state")


func _broadcast_coop_event_state() -> void:
	if not is_inside_tree() or not _is_coop_host() or not _has_connected_peer():
		return
	var payload: Array[int] = [_active_angebot_index] if _event_type == EventType.ANGEBOT else _active_question_indices
	rpc("_rpc_sync_event_state", int(_event_type), payload)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_event_state(event_type_int: int, payload: Array) -> void:
	if not _is_coop_client():
		return
	_correct_count = 0
	_current_question = 0
	_answering = false
	_angebot_chosen = false
	result_label.visible = false
	weiter_button.visible = false
	question_label.visible = true
	if event_type_int == int(EventType.ANGEBOT):
		_event_type = EventType.ANGEBOT
		var idx: int = int(payload[0]) if not payload.is_empty() else 0
		_start_angebot_event(clampi(idx, 0, ANGEBOT_POOL.size() - 1))
	else:
		_event_type = EventType.QUIZ
		_active_questions.clear()
		_active_question_indices.clear()
		for raw_idx in payload:
			var qi := clampi(int(raw_idx), 0, QUESTION_POOL.size() - 1)
			_active_question_indices.append(qi)
			_active_questions.append(QUESTION_POOL[qi])
		if _active_questions.is_empty():
			_pick_questions()
		_bind_choice_buttons(EventType.QUIZ)
		_show_question(0)


func _bind_choice_buttons(mode: EventType) -> void:
	var mode_int := int(mode)
	if _choice_buttons_mode == mode_int:
		return
	_unbind_choice_buttons()
	var btns: Array[Button] = [btn_a, btn_b, btn_c]
	for i in btns.size():
		var cb: Callable = _on_answer_pressed.bind(i) if mode == EventType.QUIZ else _on_angebot_choice.bind(i)
		btns[i].pressed.connect(cb)
	_choice_buttons_mode = mode_int


func _unbind_choice_buttons() -> void:
	if _choice_buttons_mode < 0:
		return
	var btns: Array[Button] = [btn_a, btn_b, btn_c]
	for i in btns.size():
		if not is_instance_valid(btns[i]):
			continue
		var cb_q := _on_answer_pressed.bind(i)
		if btns[i].pressed.is_connected(cb_q):
			btns[i].pressed.disconnect(cb_q)
		var cb_a := _on_angebot_choice.bind(i)
		if btns[i].pressed.is_connected(cb_a):
			btns[i].pressed.disconnect(cb_a)
	_choice_buttons_mode = -1


func _exit_tree() -> void:
	if SettingsManager:
		SettingsManager.restore_user_fps()
	if _typewriter_timer:
		_typewriter_timer.stop()
		if _typewriter_timer.timeout.is_connected(_typewriter_tick):
			_typewriter_timer.timeout.disconnect(_typewriter_tick)
	_unbind_choice_buttons()
	if weiter_button and weiter_button.pressed.is_connected(_on_weiter_pressed):
		weiter_button.pressed.disconnect(_on_weiter_pressed)


func _pick_questions() -> void:
	var indices: Array[int] = []
	for i in QUESTION_POOL.size():
		indices.append(i)
	indices.shuffle()
	_active_question_indices = indices.slice(0, 3)
	_active_questions.clear()
	for qi in _active_question_indices:
		_active_questions.append(QUESTION_POOL[qi])


func _apply_fonts() -> void:
	title_label.add_theme_font_override("font", SILKSCREEN_FONT)
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.add_theme_color_override("font_color", FORMULAR_COLOR)
	flavor_label.add_theme_font_override("font", SILKSCREEN_FONT)
	flavor_label.add_theme_font_size_override("font_size", 16)
	flavor_label.add_theme_color_override("font_color", FORMULAR_COLOR)
	question_label.add_theme_font_override("font", SILKSCREEN_FONT)
	question_label.add_theme_font_size_override("font_size", 20)
	question_label.add_theme_color_override("font_color", FORMULAR_COLOR)
	result_label.add_theme_font_override("font", SILKSCREEN_FONT)
	result_label.add_theme_font_size_override("font_size", 18)
	result_label.add_theme_color_override("font_color", FORMULAR_COLOR)
	for btn: Button in [btn_a, btn_b, btn_c, weiter_button]:
		btn.add_theme_font_override("font", SILKSCREEN_FONT)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", FORMULAR_COLOR)


func _apply_button_styles() -> void:
	for btn: Button in [btn_a, btn_b, btn_c, weiter_button]:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.04, 0.04, 0.12, 0.85)
		normal.border_color = Color(0.18, 0.18, 0.30)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(4)
		normal.content_margin_left = 12.0
		normal.content_margin_right = 12.0
		normal.content_margin_top = 8.0
		normal.content_margin_bottom = 8.0
		btn.add_theme_stylebox_override("normal", normal)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.border_color = ACCENT_CYAN
		hover.shadow_color = Color(ACCENT_CYAN.r, ACCENT_CYAN.g, ACCENT_CYAN.b, 0.45)
		hover.shadow_size = 6
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("focus", hover)
		btn.add_theme_color_override("font_color", FORMULAR_COLOR)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_focus_color", Color.WHITE)


func _show_question(index: int) -> void:
	var q := _active_questions[index]
	var full_text := "// frage %d/3:\n%s" % [index + 1, q["text"].to_lower()]
	_start_typewriter(question_label, full_text)
	var answers: Array = q.get("answers", [])
	if answers.size() < 3:
		push_warning("event_room: question has fewer than 3 answers")
		return
	btn_a.text = "a)  " + str(answers[0]).to_lower()
	btn_b.text = "b)  " + str(answers[1]).to_lower()
	btn_c.text = "c)  " + str(answers[2]).to_lower()
	answer_container.visible = true
	if _is_coop_client():
		_set_buttons_disabled(true)
	else:
		_set_buttons_disabled(false)
		btn_a.grab_focus.call_deferred()


func _start_typewriter(label: Label, text: String) -> void:
	_typewriter_full_text = text
	_typewriter_timer.stop()
	if SettingsManager and SettingsManager.get_reduced_motion():
		_typewriter_pos = text.length()
		label.text = text
		return
	_typewriter_pos = 0
	label.text = ""
	_typewriter_timer.set_meta("target_label", label)
	_typewriter_timer.start()


func _typewriter_tick() -> void:
	if not _typewriter_timer.has_meta("target_label"):
		_typewriter_timer.stop()
		return
	var label_raw: Variant = _typewriter_timer.get_meta("target_label")
	if not is_instance_valid(label_raw) or not (label_raw is Label):
		_typewriter_timer.stop()
		return
	var label := label_raw as Label
	_typewriter_pos += 1
	label.text = _typewriter_full_text.left(_typewriter_pos)
	if _typewriter_pos >= _typewriter_full_text.length():
		_typewriter_timer.stop()


var _answering: bool = false
var _angebot_chosen: bool = false


func _on_answer_pressed(answer_index: int) -> void:
	if _is_coop_client():
		return
	if _answering or _leaving or _current_question < 0 or _current_question >= _active_questions.size():
		return
	if _is_coop_host() and _has_connected_peer():
		rpc("_rpc_apply_answer", answer_index)
	_apply_answer(answer_index)


@rpc("authority", "call_remote", "reliable")
func _rpc_apply_answer(answer_index: int) -> void:
	if not _is_coop_client():
		return
	_apply_answer(answer_index)


func _apply_answer(answer_index: int) -> void:
	if _answering or _leaving or _current_question < 0 or _current_question >= _active_questions.size():
		return
	_answering = true
	_set_buttons_disabled(true)
	if answer_index == _active_questions[_current_question]["correct"]:
		_correct_count += 1

	_current_question += 1
	if not is_inside_tree():
		_answering = false
		return
	await get_tree().create_timer(0.3).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_answering = false
	if _current_question >= _active_questions.size():
		_show_result()
	else:
		_show_question(_current_question)


## ─── ANGEBOT EVENT ───────────────────────────────────────────────────────────

func _start_angebot_event(angebot_index: int = -1) -> void:
	_angebot_chosen = false
	if angebot_index < 0 or angebot_index >= ANGEBOT_POOL.size():
		angebot_index = randi() % ANGEBOT_POOL.size()
	_active_angebot_index = angebot_index
	_active_angebot = ANGEBOT_POOL[angebot_index]
	var choices: Array = _active_angebot["choices"]

	title_label.text = _active_angebot["title"]
	flavor_label.text = _active_angebot["flavor"]
	_start_typewriter(question_label, "// sonderprotokoll — bitte auswahl treffen:")

	btn_a.text = choices[0]["text"]
	btn_b.text = choices[1]["text"]
	btn_c.text = choices[2]["text"]
	answer_container.visible = true
	_bind_choice_buttons(EventType.ANGEBOT)
	if _is_coop_client():
		_set_buttons_disabled(true)
	else:
		_set_buttons_disabled(false)
		btn_a.grab_focus.call_deferred()


func _on_angebot_choice(choice_index: int) -> void:
	if _is_coop_client():
		return
	if _angebot_chosen or _leaving:
		return
	var choices: Array = _active_angebot.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return
	if _is_coop_host() and _has_connected_peer():
		rpc("_rpc_apply_angebot_choice", choice_index)
	_apply_angebot_choice(choice_index)


@rpc("authority", "call_remote", "reliable")
func _rpc_apply_angebot_choice(choice_index: int) -> void:
	if not _is_coop_client():
		return
	_apply_angebot_choice(choice_index)


func _apply_angebot_choice(choice_index: int) -> void:
	if _angebot_chosen or _leaving:
		return
	var choices: Array = _active_angebot.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return
	_angebot_chosen = true
	_set_buttons_disabled(true)
	var choice: Dictionary = choices[choice_index]
	if (choice.get("effects", []) as Array).is_empty():
		if Achievements:
			Achievements.notify_offer_declined()
	_apply_angebot_effects(choice["effects"])
	answer_container.visible = false
	question_label.visible = false
	result_label.visible = true
	_start_typewriter(result_label, choice["result"])
	weiter_button.visible = true
	if _is_coop_client():
		weiter_button.disabled = true
		weiter_button.text = "// warte auf host..."
	else:
		weiter_button.disabled = false
		weiter_button.grab_focus.call_deferred()


func _apply_angebot_effects(effects: Array) -> void:
	for fx: Dictionary in effects:
		match fx["type"]:
			"scrap":
				if EventBus:
					EventBus.scrap_gained.emit(int(fx["amount"]))
			"hp_fraction":
				if RunManager:
					var base_frac: float = RunManager.hp_fraction_on_exit if is_finite(RunManager.hp_fraction_on_exit) else 1.0
					RunManager.hp_fraction_on_exit = clampf(
						base_frac + float(fx["amount"]), 0.05, 1.0
					)


## ─── QUIZ EVENT ──────────────────────────────────────────────────────────────

func _show_result() -> void:
	answer_container.visible = false
	question_label.visible = false

	var reward_text := ""
	match _correct_count:
		3:
			_apply_hp_heal(0.30)
			reward_text = "// bio-scan complete\n3/3 korrekt. antrag genehmigt.\nheilung: +30% hp."
		2:
			_apply_hp_heal(0.10)
			reward_text = "// bio-scan complete\n2/3 korrekt. bedingt genehmigt.\nheilung: +10% hp."
		1:
			reward_text = "// bio-scan complete\n1/3 korrekt. antrag abgelehnt.\nkein effekt. bitte formular erneut ausfuellen."
		0:
			_deduct_scrap(15)
			reward_text = "// bio-scan complete\n0/3 korrekt. bearbeitungsgebuehr faellig.\n15 scrap abgezogen. meatcorp dankt sich."

	result_label.visible = true
	_start_typewriter(result_label, reward_text)
	weiter_button.visible = true
	if _is_coop_client():
		weiter_button.disabled = true
		weiter_button.text = "// warte auf host..."
	else:
		weiter_button.disabled = false
		weiter_button.grab_focus.call_deferred()


func _apply_hp_heal(fraction: float) -> void:
	if RunManager and is_finite(fraction):
		var base_frac: float = RunManager.hp_fraction_on_exit if is_finite(RunManager.hp_fraction_on_exit) else 1.0
		RunManager.hp_fraction_on_exit = clampf(
			base_frac + fraction, 0.05, 1.0
		)


func _deduct_scrap(amount: int) -> void:
	if EventBus:
		EventBus.scrap_gained.emit(-amount)


func _set_buttons_disabled(disabled: bool) -> void:
	btn_a.disabled = disabled
	btn_b.disabled = disabled
	btn_c.disabled = disabled


func _on_weiter_pressed() -> void:
	if _leaving:
		return
	if _is_coop_client():
		return
	_leaving = true
	weiter_button.disabled = true
	if EventBus:
		EventBus.event_room_complete.emit()
	var next_scene := "res://scenes/arenas/main.tscn"
	if RunManager:
		var arena_scene := RunManager.get_next_arena_scene()
		if not arena_scene.is_empty():
			next_scene = arena_scene
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		CoopManager.broadcast_load_scene(next_scene)
		return
	# LOAD-401: schwerer Wechsel ins nächste Arena/Biome → threaded.
	if GameManager:
		GameManager.transition_to_scene(next_scene)
	else:
		get_tree().change_scene_to_file(next_scene)


func _unhandled_input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	if event.is_action_pressed(&"pause"):
		if GameManager:
			if GameManager.is_paused:
				GameManager.resume_game()
			elif not GameManager.has_blocking_modal():
				GameManager.pause_game()
