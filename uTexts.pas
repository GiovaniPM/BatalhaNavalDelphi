unit uTexts;
// GERADO a partir de BatalhaNaval.html (objeto I18N). Ordem: pt, en, it, es.

interface

type
  TLang = (lgPt, lgEn, lgIt, lgEs);

const
  LangCode: array[TLang] of string = ('pt', 'en', 'it', 'es');

var
  Lang: TLang = lgPt;

function T(const Key: string): string; overload;
function T(const Key: string; const Args: array of string): string; overload;

implementation

uses
  System.SysUtils, System.Generics.Collections;

type
  TEntry = array[TLang] of string;

var
  Dict: TDictionary<string, TEntry>;

procedure Add(const Key: string; const V: array of string);
var
  E: TEntry;
  L: TLang;
begin
  for L := Low(TLang) to High(TLang) do
    E[L] := V[Ord(L)];
  Dict.Add(Key, E);
end;

procedure Load0;
begin
  Add('title', [
    'Batalha Naval',
    'Naval Battle',
    'Battaglia navale',
    'Batalla naval']);
  Add('subtitle', [
    'Encontre e afunde a frota inimiga antes que ela afunde a sua',
    'Find and sink the enemy fleet before it sinks yours',
    'Trova e affonda la flotta nemica prima che affondi la tua',
    'Encuentra y hunde la flota enemiga antes de que hunda la tuya']);
  Add('newGame', [
    'Nova partida',
    'New game',
    'Nuova partita',
    'Nueva partida']);
  Add('rules', [
    'Regras',
    'Rules',
    'Regole',
    'Reglas']);
  Add('sound', [
    'Som',
    'Sound',
    'Audio',
    'Sonido']);
  Add('theme', [
    'Tema claro ou escuro',
    'Light or dark theme',
    'Tema chiaro o scuro',
    'Tema claro u oscuro']);
  Add('lang', [
    'Idioma',
    'Language',
    'Lingua',
    'Idioma']);
  Add('yourFleet', [
    'Sua frota',
    'Your fleet',
    'La tua flotta',
    'Tu flota']);
  Add('enemyWaters', [
    'Águas inimigas',
    'Enemy waters',
    'Acque nemiche',
    'Aguas enemigas']);
  Add('afloat', [
    '{0} de {1} navios na água',
    '{0} of {1} ships afloat',
    '{0} navi su {1} a galla',
    '{0} de {1} barcos a flote']);
  Add('placeTitle', [
    'Posicione sua frota',
    'Deploy your fleet',
    'Schiera la tua flotta',
    'Coloca tu flota']);
  Add('placeHint', [
    'Escolha um navio e toque no seu tabuleiro. Girar (tecla R) muda a direção. Toque num navio já posto para tirá-lo do luga' +
      'r. No teclado: setas movem, Enter posiciona.',
    'Pick a ship and tap your board. Rotate (R key) changes direction. Tap a placed ship to pick it up again. Keyboard: arrow' + 's move, Enter places.',
    'Scegli una nave e tocca il tuo campo. Ruota (tasto R) cambia direzione. Tocca una nave già posata per riprenderla. Da ta' +
      'stiera: frecce per muovere, Invio per posare.',
    'Elige un barco y toca tu tablero. Girar (tecla R) cambia la dirección. Toca un barco ya colocado para quitarlo. Con tecl' +
      'ado: flechas para mover, Enter para colocar.']);
  Add('rotateH', [
    'Girar (R): horizontal',
    'Rotate (R): horizontal',
    'Ruota (R): orizzontale',
    'Girar (R): horizontal']);
  Add('rotateV', [
    'Girar (R): vertical',
    'Rotate (R): vertical',
    'Ruota (R): verticale',
    'Girar (R): vertical']);
  Add('random', [
    'Aleatório',
    'Random',
    'Casuale',
    'Aleatorio']);
  Add('clear', [
    'Limpar',
    'Clear',
    'Svuota',
    'Vaciar']);
  Add('startBattle', [
    'Começar batalha',
    'Start battle',
    'Inizia la battaglia',
    'Empezar la batalla']);
  Add('cantPlace', [
    'Não cabe aí.',
    'It does not fit there.',
    'Non ci sta.',
    'No cabe ahí.']);
  Add('cantTouch', [
    'Não cabe aí: os navios não podem encostar, nem na diagonal.',
    'It does not fit there: ships may not touch, not even diagonally.',
    'Non ci sta: le navi non possono toccarsi, nemmeno in diagonale.',
    'No cabe ahí: los barcos no pueden tocarse, ni en diagonal.']);
  Add('placed', [
    '{0} posicionado em {1}.',
    '{0} placed at {1}.',
    '{0} posata in {1}.',
    '{0} colocado en {1}.']);
  Add('pickedUp', [
    '{0} retirado. Escolha outro lugar.',
    '{0} picked up. Choose another spot.',
    '{0} ripresa. Scegli un altro posto.',
    '{0} retirado. Elige otro lugar.']);
  Add('selectShip', [
    'Escolha um navio na lista acima.',
    'Pick a ship from the list above.',
    'Scegli una nave dall’elenco sopra.',
    'Elige un barco de la lista de arriba.']);
  Add('fleetReady', [
    'Frota pronta. Toque em Começar batalha.',
    'Fleet ready. Tap Start battle.',
    'Flotta pronta. Tocca Inizia la battaglia.',
    'Flota lista. Toca Empezar la batalla.']);
  Add('placing', [
    'Posicionando',
    'Deploying',
    'Schieramento',
    'Despliegue']);
  Add('chipMe', [
    'Sua vez',
    'Your turn',
    'Tocca a te',
    'Tu turno']);
  Add('chipFoe', [
    'Vez do inimigo',
    'Enemy turn',
    'Turno nemico',
    'Turno enemigo']);
  Add('chipOver', [
    'Fim',
    'Over',
    'Fine',
    'Fin']);
  Add('yourTurn', [
    'Escolha um alvo nas águas inimigas.',
    'Choose a target in enemy waters.',
    'Scegli un bersaglio nelle acque nemiche.',
    'Elige un objetivo en aguas enemigas.']);
  Add('yourTurnSalvo', [
    'Marque {0} alvos nas águas inimigas e dispare a salva.',
    'Mark {0} targets in enemy waters and fire the salvo.',
    'Segna {0} bersagli nelle acque nemiche e spara la salva.',
    'Marca {0} objetivos en aguas enemigas y dispara la salva.']);
  Add('extraShot', [
    'Acertou: atire de novo.',
    'Hit: fire again.',
    'Colpito: spara ancora.',
    'Tocado: dispara otra vez.']);
end;

procedure Load1;
begin
  Add('enemyTurn', [
    'O inimigo está mirando…',
    'The enemy is taking aim…',
    'Il nemico prende la mira…',
    'El enemigo está apuntando…']);
  Add('alreadyShot', [
    'Você já atirou em {0}.',
    'You already fired at {0}.',
    'Hai già sparato in {0}.',
    'Ya disparaste a {0}.']);
  Add('youMiss', [
    'Você atirou em {0}: água.',
    'You fired at {0}: miss.',
    'Hai sparato in {0}: acqua.',
    'Disparaste a {0}: agua.']);
  Add('youHit', [
    'Você atirou em {0}: acertou!',
    'You fired at {0}: hit!',
    'Hai sparato in {0}: colpito!',
    'Disparaste a {0}: ¡tocado!']);
  Add('youSunk', [
    'Você atirou em {0} e afundou o {1} inimigo!',
    'You fired at {0} and sank the enemy {1}!',
    'Hai sparato in {0} e affondato una nave nemica: {1}!',
    '¡Disparaste a {0} y hundiste el {1} enemigo!']);
  Add('foeMiss', [
    'O inimigo atirou em {0}: água.',
    'The enemy fired at {0}: miss.',
    'Il nemico ha sparato in {0}: acqua.',
    'El enemigo disparó a {0}: agua.']);
  Add('foeHit', [
    'O inimigo atirou em {0} e acertou seu {1}!',
    'The enemy fired at {0} and hit your {1}!',
    'Il nemico ha sparato in {0}: nave colpita ({1})!',
    '¡El enemigo disparó a {0} y alcanzó tu {1}!']);
  Add('foeSunk', [
    'O inimigo atirou em {0} e afundou seu {1}!',
    'The enemy fired at {0} and sank your {1}!',
    'Il nemico ha sparato in {0}: nave affondata ({1})!',
    '¡El enemigo disparó a {0} y hundió tu {1}!']);
  Add('youStart', [
    'Você começa.',
    'You go first.',
    'Inizi tu.',
    'Empiezas tú.']);
  Add('foeStart', [
    'O inimigo começa.',
    'The enemy goes first.',
    'Inizia il nemico.',
    'Empieza el enemigo.']);
  Add('salvoInfo', [
    'Alvos marcados: {0} de {1}',
    'Targets marked: {0} of {1}',
    'Bersagli segnati: {0} su {1}',
    'Objetivos marcados: {0} de {1}']);
  Add('fire', [
    'Disparar (F)',
    'Fire (F)',
    'Fuoco (F)',
    'Disparar (F)']);
  Add('clearTargets', [
    'Limpar alvos',
    'Clear targets',
    'Togli bersagli',
    'Quitar objetivos']);
  Add('salvoFull', [
    'Todos os alvos marcados. Dispare ou toque num alvo para desmarcá-lo.',
    'All targets marked. Fire, or tap a target to unmark it.',
    'Tutti i bersagli segnati. Spara, o tocca un bersaglio per toglierlo.',
    'Todos los objetivos marcados. Dispara o toca un objetivo para quitarlo.']);
  Add('win', [
    'Vitória!',
    'Victory!',
    'Vittoria!',
    '¡Victoria!']);
  Add('lose', [
    'Derrota',
    'Defeat',
    'Sconfitta',
    'Derrota']);
  Add('winText', [
    'Você afundou toda a frota inimiga em {0} tiros, ao longo de {1} turnos.',
    'You sank the whole enemy fleet with {0} shots over {1} turns.',
    'Hai affondato tutta la flotta nemica con {0} colpi in {1} turni.',
    'Hundiste toda la flota enemiga con {0} disparos en {1} turnos.']);
  Add('loseText', [
    'O inimigo afundou toda a sua frota. Navios inimigos que restavam: {0}. Eles agora aparecem no tabuleiro inimigo.',
    'The enemy sank your whole fleet. Enemy ships still afloat: {0}. They are now shown on the enemy board.',
    'Il nemico ha affondato tutta la tua flotta. Navi nemiche ancora a galla: {0}. Ora sono visibili nel campo nemico.',
    'El enemigo hundió toda tu flota. Barcos enemigos que quedaban: {0}. Ahora aparecen en el tablero enemigo.']);
  Add('you', [
    'Você',
    'You',
    'Tu',
    'Tú']);
  Add('enemy', [
    'Inimigo',
    'Enemy',
    'Nemico',
    'Enemigo']);
  Add('shots', [
    'Tiros',
    'Shots',
    'Colpi',
    'Disparos']);
  Add('hits', [
    'Acertos',
    'Hits',
    'Centri',
    'Aciertos']);
  Add('accuracy', [
    'Precisão',
    'Accuracy',
    'Precisione',
    'Precisión']);
  Add('endMeta', [
    'Semente {0} · Nível: {1} · Partidas: {2} · Vitórias: {3}',
    'Seed {0} · Level: {1} · Games: {2} · Wins: {3}',
    'Seme {0} · Livello: {1} · Partite: {2} · Vittorie: {3}',
    'Semilla {0} · Nivel: {1} · Partidas: {2} · Victorias: {3}']);
  Add('viewBoard', [
    'Ver tabuleiros',
    'View boards',
    'Guarda i campi',
    'Ver tableros']);
  Add('options', [
    'Opções',
    'Options',
    'Opzioni',
    'Opciones']);
  Add('again', [
    'Jogar de novo',
    'Play again',
    'Gioca ancora',
    'Jugar otra vez']);
  Add('setupTitle', [
    'Nova partida',
    'New game',
    'Nuova partita',
    'Nueva partida']);
  Add('level', [
    'Inimigo',
    'Enemy',
    'Nemico',
    'Enemigo']);
  Add('lvEasy', [
    'Recruta (fácil)',
    'Recruit (easy)',
    'Recluta (facile)',
    'Recluta (fácil)']);
end;

procedure Load2;
begin
  Add('lvNormal', [
    'Oficial (normal)',
    'Officer (normal)',
    'Ufficiale (normale)',
    'Oficial (normal)']);
  Add('lvHard', [
    'Almirante (difícil)',
    'Admiral (hard)',
    'Ammiraglio (difficile)',
    'Almirante (difícil)']);
  Add('mode', [
    'Regra de tiro',
    'Firing rule',
    'Regola di tiro',
    'Regla de disparo']);
  Add('mdClassic', [
    'Um tiro por vez',
    'One shot per turn',
    'Un colpo per turno',
    'Un disparo por turno']);
  Add('mdExtra', [
    'Acertou, atira de novo',
    'Hit and fire again',
    'Se colpisci, spari ancora',
    'Si aciertas, repites']);
  Add('mdSalvo', [
    'Salva: um tiro por navio na água',
    'Salvo: one shot per ship afloat',
    'Salva: un colpo per nave a galla',
    'Salva: un disparo por barco a flote']);
  Add('fleet', [
    'Frota',
    'Fleet',
    'Flotta',
    'Flota']);
  Add('flClassic', [
    'Clássica: 5 navios, 17 casas',
    'Classic: 5 ships, 17 squares',
    'Classica: 5 navi, 17 caselle',
    'Clásica: 5 barcos, 17 casillas']);
  Add('flBig', [
    'Grande: 9 navios, 27 casas',
    'Large: 9 ships, 27 squares',
    'Grande: 9 navi, 27 caselle',
    'Grande: 9 barcos, 27 casillas']);
  Add('touch', [
    'Navios encostados',
    'Ships touching',
    'Navi a contatto',
    'Barcos en contacto']);
  Add('tcNo', [
    'Não podem encostar',
    'Not allowed',
    'Non ammesse',
    'No permitido']);
  Add('tcYes', [
    'Podem encostar',
    'Allowed',
    'Ammesse',
    'Permitido']);
  Add('first', [
    'Quem começa',
    'Who goes first',
    'Chi inizia',
    'Quién empieza']);
  Add('ftMe', [
    'Você',
    'You',
    'Tu',
    'Tú']);
  Add('ftFoe', [
    'Inimigo',
    'Enemy',
    'Nemico',
    'Enemigo']);
  Add('ftRand', [
    'Sorteio',
    'Random draw',
    'Sorteggio',
    'Sorteo']);
  Add('speed', [
    'Animações',
    'Animations',
    'Animazioni',
    'Animaciones']);
  Add('spNormal', [
    'Completas',
    'Full',
    'Complete',
    'Completas']);
  Add('spFast', [
    'Rápidas',
    'Fast',
    'Rapide',
    'Rápidas']);
  Add('spOff', [
    'Desligadas',
    'Off',
    'Disattivate',
    'Desactivadas']);
  Add('seed', [
    'Semente (opcional)',
    'Seed (optional)',
    'Seme (facoltativo)',
    'Semilla (opcional)']);
  Add('seedHint', [
    'Vazio: sorteada. Com a mesma semente, a frota inimiga fica no mesmo lugar e o computador repete as jogadas, se você joga' + 'r igual.',
    'Empty: random. With the same seed the enemy fleet sits in the same place and the computer repeats its moves, if you play' + ' the same way.',
    'Vuoto: casuale. Con lo stesso seme la flotta nemica è nello stesso posto e il computer ripete le mosse, se giochi allo s' + 'tesso modo.',
    'Vacío: al azar. Con la misma semilla la flota enemiga queda en el mismo lugar y el ordenador repite sus jugadas, si jueg' + 'as igual.']);
  Add('start', [
    'Começar',
    'Start',
    'Inizia',
    'Empezar']);
  Add('cancel', [
    'Cancelar',
    'Cancel',
    'Annulla',
    'Cancelar']);
  Add('close', [
    'Fechar',
    'Close',
    'Chiudi',
    'Cerrar']);
  Add('confirmNew', [
    'Abandonar a partida atual?',
    'Abandon the current game?',
    'Abbandonare la partita in corso?',
    '¿Abandonar la partida actual?']);
  Add('log', [
    'Diário de bordo',
    'Logbook',
    'Diario di bordo',
    'Cuaderno de bitácora']);
  Add('foot', [
    'Giovani Perotto Mesquita · Porto Alegre, RS',
    'Giovani Perotto Mesquita · Porto Alegre, RS',
    'Giovani Perotto Mesquita · Porto Alegre, RS',
    'Giovani Perotto Mesquita · Porto Alegre, RS']);
  Add('more', [
    'Mais projetos',
    'More projects',
    'Altri progetti',
    'Más proyectos']);
  Add('sunkTag', [
    'afundado',
    'sunk',
    'affondata',
    'hundido']);
end;

procedure Load3;
begin
  Add('cineSunk', [
    'AFUNDADO: {0}',
    'SUNK: {0}',
    'NAVE AFFONDATA: {0}',
    'HUNDIDO: {0}']);
  Add('lgMiss', [
    'água',
    'miss',
    'acqua',
    'agua']);
  Add('lgHit', [
    'acerto',
    'hit',
    'colpito',
    'tocado']);
  Add('lgSunk', [
    'navio escuro: afundado',
    'dark ship: sunk',
    'nave scura: affondata',
    'barco oscuro: hundido']);
  Add('boardMe', [
    'Seu tabuleiro. Setas movem o cursor; Enter posiciona; R gira.',
    'Your board. Arrows move the cursor; Enter places; R rotates.',
    'Il tuo campo. Le frecce muovono il cursore; Invio posa; R ruota.',
    'Tu tablero. Las flechas mueven el cursor; Enter coloca; R gira.']);
  Add('boardFoe', [
    'Tabuleiro inimigo. Setas movem a mira; Enter atira ou marca o alvo; F dispara a salva.',
    'Enemy board. Arrows move the sight; Enter fires or marks a target; F fires the salvo.',
    'Campo nemico. Le frecce muovono il mirino; Invio spara o segna il bersaglio; F spara la salva.',
    'Tablero enemigo. Las flechas mueven la mira; Enter dispara o marca el objetivo; F dispara la salva.']);
  Add('stUnknown', [
    'desconhecido',
    'unknown',
    'sconosciuto',
    'desconocido']);
  Add('stMiss', [
    'água',
    'miss',
    'acqua',
    'agua']);
  Add('stHit', [
    'acerto',
    'hit',
    'colpito',
    'tocado']);
  Add('stSunk', [
    'navio afundado',
    'sunk ship',
    'nave affondata',
    'barco hundido']);
  Add('stSea', [
    'mar',
    'sea',
    'mare',
    'mar']);
  Add('stShip', [
    'seu {0}',
    'your {0}',
    'tua nave: {0}',
    'tu {0}']);
  Add('stTarget', [
    'alvo marcado',
    'target marked',
    'bersaglio segnato',
    'objetivo marcado']);
  Add('s_carrier', [
    'Porta-aviões',
    'Aircraft carrier',
    'Portaerei',
    'Portaaviones']);
  Add('s_battleship', [
    'Encouraçado',
    'Battleship',
    'Corazzata',
    'Acorazado']);
  Add('s_cruiser', [
    'Cruzador',
    'Cruiser',
    'Incrociatore',
    'Crucero']);
  Add('s_sub', [
    'Submarino',
    'Submarine',
    'Sottomarino',
    'Submarino']);
  Add('s_destroyer', [
    'Contratorpedeiro',
    'Destroyer',
    'Cacciatorpediniere',
    'Destructor']);
  Add('rulesTitle', [
    'Como se joga',
    'How to play',
    'Come si gioca',
    'Cómo se juega']);
  Add('rulesBody', [
    'Cada lado tem um mar de 10 por 10 casas, com colunas de A a J e linhas de 1 a 10. Você vê a sua frota e não vê a do inim' + 'igo.'#10'#Frota'#10 +
      '|Navio'#9'Casas'#9'Clássica'#9'Grande'#10'|Porta-aviões'#9'5'#9'1'#9'1'#10'|Encouraçado'#9'4'#9'1'#9'1'#10'|Cruzador'#9'3'#9'1'#9'2'#10'|Submarino' +
      #9'3'#9'1'#9'2'#10'|Contratorpedeiro'#9'2'#9'1'#9'3'#10'#Preparação'#10 +
      'Os navios ficam em linha reta, na horizontal ou na vertical. Na opção padrão eles não podem encostar, nem pela diagonal.' +
      ' Use Aleatório se quiser começar logo.'#10'#Batalha'#10 +
      '*Na sua vez, escolha uma casa das águas inimigas. A resposta é água (círculo branco) ou acerto (cruz e fogo).'#10 +
      '*Quando todas as casas de um navio são atingidas, ele afunda: o nome é anunciado e o casco aparece escuro no tabuleiro.'#10 +
      '*Vence quem afundar primeiro toda a frota do outro.'#10'#Regras de tiro'#10'*Um tiro por vez: cada lado dá um tiro e passa a vez.'#10 +
      '*Acertou, atira de novo: a vez continua enquanto você acertar.'#10 +
      '*Salva: você dá, de uma vez, um tiro para cada navio seu ainda na água. Quanto mais navios perde, menos tiros tem.'#10'#O inimigo'#10 +
      '*Recruta atira quase ao acaso.'#10'*Oficial procura em xadrez e, depois de um acerto, segue a linha do navio.'#10 +
      '*Almirante calcula em que casas os navios que restam ainda cabem e atira onde cabem mais.'#10 +
      'O computador só usa o que você também saberia: onde atirou, o que acertou e quais navios afundaram.'#10'#Controles'#10 +
      'Mouse ou toque. No teclado, Tab chega ao tabuleiro, as setas movem a mira, Enter atira, R gira o navio e F dispara a sal' + 'va.',
    'Each side has a 10 by 10 sea, with columns A to J and rows 1 to 10. You see your own fleet and not the enemy’s.'#10'#Fleet'#10'|Ship'#9'Squares'#9 +
      'Classic'#9'Large'#10'|Aircraft carrier'#9'5'#9'1'#9'1'#10'|Battleship'#9'4'#9'1'#9'1'#10'|Cruiser'#9'3'#9'1'#9'2'#10'|Submarine'#9'3'#9'1'#9'2'#10 +
      '|Destroyer'#9'2'#9'1'#9'3'#10'#Setup'#10 +
      'Ships lie in a straight line, horizontal or vertical. By default they may not touch, not even diagonally. Use Random to ' + 'start right away.'#10 +
      '#Battle'#10'*On your turn, choose a square in enemy waters. The answer is miss (white circle) or hit (cross and fire).'#10 +
      '*When every square of a ship has been hit, it sinks: its name is announced and the hull shows dark on the board.'#10 +
      '*The first side to sink the whole opposing fleet wins.'#10'#Firing rules'#10'*One shot per turn: each side fires once and passes.'#10 +
      '*Hit and fire again: your turn goes on as long as you keep hitting.'#10 +
      '*Salvo: you fire, all at once, one shot for each of your ships still afloat. The more ships you lose, the fewer shots yo' + 'u get.'#10'#The enemy' +
      #10'*Recruit fires almost at random.'#10'*Officer searches in a checkerboard pattern and, after a hit, follows the line of the ship.'#10 +
      '*Admiral works out where the remaining ships could still fit and fires where most of them fit.'#10 +
      'The computer only uses what you would also know: where it fired, what it hit and which ships sank.'#10'#Controls'#10 +
      'Mouse or touch. On the keyboard, Tab reaches the board, arrows move the sight, Enter fires, R rotates the ship and F fir' + 'es the salvo.',
    'Ogni parte ha un mare di 10 per 10 caselle, con colonne dalla A alla J e righe da 1 a 10. Vedi la tua flotta ma non quel' + 'la nemica.'#10'#Flotta' +
      #10'|Nave'#9'Caselle'#9'Classica'#9'Grande'#10'|Portaerei'#9'5'#9'1'#9'1'#10'|Corazzata'#9'4'#9'1'#9'1'#10'|Incrociatore'#9'3'#9'1'#9'2'#10 +
      '|Sottomarino'#9'3'#9'1'#9'2'#10'|Cacciatorpediniere'#9'2'#9'1'#9'3'#10'#Preparazione'#10 +
      'Le navi stanno in linea retta, in orizzontale o in verticale. Con l’opzione predefinita non possono toccarsi, nemmeno in' +
      ' diagonale. Usa Casuale per iniziare subito.'#10'#Battaglia'#10 +
      '*Al tuo turno scegli una casella delle acque nemiche. La risposta è acqua (cerchio bianco) o colpito (croce e fuoco).'#10 +
      '*Quando tutte le caselle di una nave sono colpite, la nave affonda: il nome viene annunciato e lo scafo appare scuro nel' + ' campo.'#10 +
      '*Vince chi affonda per primo tutta la flotta avversaria.'#10'#Regole di tiro'#10'*Un colpo per turno: ogni parte spara una volta e passa.'#10 +
      '*Se colpisci, spari ancora: il turno continua finché colpisci.'#10 +
      '*Salva: spari tutto insieme un colpo per ogni tua nave ancora a galla. Più navi perdi, meno colpi hai.'#10'#Il nemico'#10 +
      '*Recluta spara quasi a caso.'#10'*Ufficiale cerca a scacchiera e, dopo un centro, segue la linea della nave.'#10 +
      '*Ammiraglio calcola dove le navi rimaste possono ancora stare e spara dove ce ne stanno di più.'#10 +
      'Il computer usa solo ciò che sapresti anche tu: dove ha sparato, cosa ha colpito e quali navi sono affondate.'#10'#Comandi'#10 +
      'Mouse o tocco. Da tastiera, Tab raggiunge il campo, le frecce muovono il mirino, Invio spara, R ruota la nave e F spara ' + 'la salva.',
    'Cada lado tiene un mar de 10 por 10 casillas, con columnas de la A a la J y filas del 1 al 10. Ves tu flota y no la del ' + 'enemigo.'#10'#Flota'#10 +
      '|Barco'#9'Casillas'#9'Clásica'#9'Grande'#10'|Portaaviones'#9'5'#9'1'#9'1'#10'|Acorazado'#9'4'#9'1'#9'1'#10'|Crucero'#9'3'#9'1'#9'2'#10'|Submarino'#9 +
      '3'#9'1'#9'2'#10'|Destructor'#9'2'#9'1'#9'3'#10'#Preparación'#10 +
      'Los barcos van en línea recta, en horizontal o en vertical. Con la opción por defecto no pueden tocarse, ni en diagonal.' +
      ' Usa Aleatorio para empezar enseguida.'#10'#Batalla'#10 +
      '*En tu turno, elige una casilla de las aguas enemigas. La respuesta es agua (círculo blanco) o tocado (cruz y fuego).'#10 +
      '*Cuando todas las casillas de un barco han sido alcanzadas, el barco se hunde: se anuncia su nombre y el casco aparece o' + 'scuro en el tablero.' +
      #10'*Gana quien hunda primero toda la flota contraria.'#10'#Reglas de disparo'#10'*Un disparo por turno: cada lado dispara una vez y pasa.'#10 +
      '*Si aciertas, repites: tu turno sigue mientras aciertes.'#10 +
      '*Salva: disparas de una vez un tiro por cada barco tuyo aún a flote. Cuantos más barcos pierdes, menos tiros tienes.'#10'#El enemigo'#10 +
      '*Recluta dispara casi al azar.'#10'*Oficial busca en damero y, tras un acierto, sigue la línea del barco.'#10 +
      '*Almirante calcula dónde caben todavía los barcos que quedan y dispara donde caben más.'#10 +
      'El ordenador solo usa lo que tú también sabrías: dónde disparó, qué alcanzó y qué barcos se hundieron.'#10'#Controles'#10 +
      'Ratón o toque. Con teclado, Tab llega al tablero, las flechas mueven la mira, Enter dispara, R gira el barco y F dispara' + ' la salva.']);
end;

function T(const Key: string): string;
var
  E: TEntry;
begin
  if Dict.TryGetValue(Key, E) then
    Result := E[Lang]
  else
    Result := Key;
end;

function T(const Key: string; const Args: array of string): string;
var
  I: Integer;
begin
  Result := T(Key);
  for I := 0 to High(Args) do
    Result := StringReplace(Result, '{' + IntToStr(I) + '}', Args[I], [rfReplaceAll]);
end;

initialization
  Dict := TDictionary<string, TEntry>.Create;
  Load0;
  Load1;
  Load2;
  Load3;

finalization
  Dict.Free;

end.
