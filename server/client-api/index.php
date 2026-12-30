<?php
/**
 * API Client KC-vpn / ShaHaN
 * À déposer sur le VPS dans : /var/www/html/p/client-api/index.php
 *
 * Objectif : permettre à l'appli de vérifier un compte utilisateur final
 * (username + password = le compte SSH créé via le panel admin) et de
 * récupérer UNIQUEMENT ses propres informations (jamais les identifiants
 * admin, jamais les infos d'un autre utilisateur).
 *
 * Reprend la même base MySQL que l'API Admin déjà en place :
 * base ShaHaN, table users (id, username, password, traffic, multiuser,
 * days, enable).
 */

header('Content-Type: application/json');

// --- Connexion base de données -------------------------------------------
// À REMPLACER par les vrais identifiants (les mêmes que ceux utilisés par
// /p/admin-api/index.php, pour rester cohérent avec ce qui existe déjà).
$DB_HOST = '127.0.0.1';
$DB_NAME = 'ShaHaN';
$DB_USER = 'A_REMPLACER';
$DB_PASS = 'A_REMPLACER';

// Host/port SSH renvoyés à l'appli pour établir le tunnel.
// Le port est lu dans la table server_config (modifiable depuis le
// panel admin, sans toucher ce fichier). Le host reste fixe ici.
$SSH_HOST = 'TON-IP-DU-VPS';

function repondre($donnees, $code = 200) {
    http_response_code($code);
    echo json_encode($donnees);
    exit;
}

$action = $_GET['act'] ?? '';

if ($action !== 'login') {
    repondre(['ok' => false, 'err' => 'action_inconnue'], 400);
}

$username = trim($_POST['username'] ?? '');
$password = $_POST['password'] ?? '';

if ($username === '' || $password === '') {
    repondre(['ok' => false, 'err' => 'champs_manquants'], 400);
}

try {
    $pdo = new PDO(
        "mysql:host=$DB_HOST;dbname=$DB_NAME;charset=utf8mb4",
        $DB_USER,
        $DB_PASS,
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
    );
} catch (Exception $e) {
    repondre(['ok' => false, 'err' => 'serveur_indisponible'], 500);
}

$stmt = $pdo->prepare(
    'SELECT id, username, password, traffic, multiuser, days, enable
     FROM users WHERE username = :username LIMIT 1'
);
$stmt->execute(['username' => $username]);
$compte = $stmt->fetch(PDO::FETCH_ASSOC);

// Port SSH courant, lu dans server_config (une seule ligne, modifiable
// depuis le panel admin sans toucher au code).
$SSH_PORT = 22;
$ligneConfig = $pdo->query('SELECT ssh_port FROM server_config LIMIT 1')->fetch(PDO::FETCH_ASSOC);
if ($ligneConfig && !empty($ligneConfig['ssh_port'])) {
    $SSH_PORT = (int) $ligneConfig['ssh_port'];
}

if (!$compte) {
    repondre(['ok' => false, 'err' => 'invalid']);
}

// --- Vérification du mot de passe -----------------------------------------
// HYPOTHÈSE à confirmer selon ce que admin-api stocke réellement :
// - si le mot de passe est haché (bcrypt, commence par $2y$...), on utilise
//   password_verify()
// - sinon on suppose un stockage en clair (courant pour un simple panel de
//   comptes SSH), et on compare directement.
$motDePasseValide = false;
if (preg_match('/^\$2y\$/', $compte['password'])) {
    $motDePasseValide = password_verify($password, $compte['password']);
} else {
    $motDePasseValide = hash_equals($compte['password'], $password);
}

if (!$motDePasseValide) {
    repondre(['ok' => false, 'err' => 'invalid']);
}

// --- Vérification du statut (révoqué ou non) -------------------------------
$estActif = $compte['enable'] === '1'
    || $compte['enable'] === 1
    || $compte['enable'] === true
    || strtolower((string) $compte['enable']) === 'true';

if (!$estActif) {
    repondre(['ok' => false, 'err' => 'revoked']);
}

// --- Réponse : uniquement les infos du compte SSH de CET utilisateur ------
repondre([
    'ok' => true,
    'username' => $compte['username'],
    'traffic' => (float) $compte['traffic'],
    'days' => (int) $compte['days'],
    'ssh' => [
        'host' => $SSH_HOST,
        'port' => $SSH_PORT,
        'username' => $compte['username'],
        // Le mot de passe SSH Linux du compte = celui saisi et vérifié
        // ci-dessus (même valeur que celle créée par useradd côté admin).
        'password' => $password,
    ],
]);
