#!/bin/bash
# Test complet de l'API CampusLost (deux comptes)
B=${API:-http://localhost/campuslost/api}
D=$(cd "$(dirname "$0")" && pwd)   # dossier de ce script
j() { python3 -c "import sys,json;d=json.load(sys.stdin);print($1)"; }
echo "1. Connexion démo"; R=$(curl -s -X POST "$B/auth.php?action=connexion" -d '{"email":"demo@ugb.edu.sn","motDePasse":"campus123"}'); echo "$R"; TD=$(echo "$R"|j 'd["jeton"]')
echo "2. Mauvais mot de passe"; curl -s -X POST "$B/auth.php?action=connexion" -d '{"email":"demo@ugb.edu.sn","motDePasse":"x"}' -w " [%{http_code}]\n"
echo "3. Inscription Fatou"; R=$(curl -s -X POST "$B/auth.php?action=inscription" -d '{"prenom":"Fatou","nom":"Fall","email":"fatou@ugb.edu.sn","telephone":"774629779","motDePasse":"secret12"}'); echo "$R"; TF=$(echo "$R"|j 'd["jeton"]')
echo "4. Inscription en double"; curl -s -X POST "$B/auth.php?action=inscription" -d '{"prenom":"F","nom":"F","email":"fatou@ugb.edu.sn","motDePasse":"secret12"}' -w " [%{http_code}]\n"
echo "5. moi"; curl -s -H "Authorization: Bearer $TF" "$B/auth.php?action=moi"; echo
echo "6. Fatou publie une annonce trouvée avec photo"; PHOTO="data:image/png;base64,$(base64 -w0 $D/../../assets/images/objets/parapluie.png 2>/dev/null || echo iVBORw0KGgo=)"
python3 - "$PHOTO" > /tmp/corps.json <<'P'
import json,sys; print(json.dumps({"titre":"Parapluie rouge","description":"Trouvé à l'arrêt de bus","type":"trouve","date":"08/12/2026","categorie":"Autres","lieu":"Arrêt de bus","photo":sys.argv[1]}))
P
R=$(curl -s -X POST -H "Authorization: Bearer $TF" "$B/annonces.php" --data @/tmp/corps.json); echo "$R" | head -c 400; echo; A=$(echo "$R"|j 'd["id"]')
ls $D/../api/uploads
echo "7. Liste (démo)"; curl -s -H "Authorization: Bearer $TD" "$B/annonces.php" | j 'len(d), d[0]["titre"], d[0]["auteurNom"], d[0]["photoUrl"]'
echo "8. Démo essaie de supprimer l'annonce de Fatou"; curl -s -X DELETE -H "Authorization: Bearer $TD" "$B/annonces.php?id=$A" -w " [%{http_code}]\n"
echo "9. Démo réclame"; curl -s -X POST -H "Authorization: Bearer $TD" "$B/reclamations.php" -d "{\"annonceId\":\"$A\",\"message\":\"C'est le mien\",\"detail\":\"Manche en bois\"}" -w " [%{http_code}]\n"
echo "10. Fatou réclame sa propre annonce"; curl -s -X POST -H "Authorization: Bearer $TF" "$B/reclamations.php" -d "{\"annonceId\":\"$A\",\"detail\":\"x\"}" -w " [%{http_code}]\n"
echo "11. Demandes vues par Fatou"; R=$(curl -s -H "Authorization: Bearer $TF" "$B/reclamations.php"); echo "$R"; RID=$(echo "$R"|j 'd[0]["id"]')
echo "12. Démo essaie d'accepter"; curl -s -X POST -H "Authorization: Bearer $TD" "$B/reclamations.php?id=$RID&action=accepter" -w " [%{http_code}]\n"
echo "13. Démo ouvre une conversation"; R=$(curl -s -X POST -H "Authorization: Bearer $TD" "$B/conversations.php" -d "{\"annonceId\":\"$A\"}"); echo "$R"; C=$(echo "$R"|j 'd["id"]')
echo "13b. rouvrir = même id"; curl -s -X POST -H "Authorization: Bearer $TD" "$B/conversations.php" -d "{\"annonceId\":\"$A\"}"; echo
curl -s -X POST -H "Authorization: Bearer $TD" "$B/conversations.php?id=$C&action=message" -d '{"texte":"Bonjour, je passe à 16 h ?"}' -w " [%{http_code}]\n"
echo "14. Conversations de Fatou"; curl -s -H "Authorization: Bearer $TF" "$B/conversations.php" | j 'd[0]["visiteurNom"], d[0]["messages"][0]["texte"], d[0]["messages"][0]["lu"]'
curl -s -X POST -H "Authorization: Bearer $TF" "$B/conversations.php?id=$C&action=lu" >/dev/null
curl -s -H "Authorization: Bearer $TF" "$B/conversations.php" | j '"lu après :", d[0]["messages"][0]["lu"]'
echo "15. Fatou accepte"; curl -s -X POST -H "Authorization: Bearer $TF" "$B/reclamations.php?id=$RID&action=accepter" -w " [%{http_code}]\n"
mysql -uroot -N -e "USE campuslost; SELECT statut FROM annonce WHERE id=$A; SELECT statut FROM reclamation WHERE id=$RID;"
echo "16. Bloquer puis écrire"; curl -s -X POST -H "Authorization: Bearer $TF" "$B/conversations.php?id=$C&action=bloquer" >/dev/null; curl -s -X POST -H "Authorization: Bearer $TD" "$B/conversations.php?id=$C&action=message" -d '{"texte":"?"}' -w " [%{http_code}]\n"
echo "17. Signalement"; curl -s -X POST -H "Authorization: Bearer $TD" "$B/signalements.php" -d "{\"cible\":\"annonce\",\"cibleId\":\"$A\",\"motif\":\"Fausse annonce\"}" -w " [%{http_code}]\n"
echo "18. Profil"; curl -s -X PUT -H "Authorization: Bearer $TF" "$B/auth.php?action=profil" -d '{"prenom":"Fatou","nom":"Fall","telephone":"770000001"}'; echo
echo "19. Fatou supprime son annonce (cascade)"; curl -s -X DELETE -H "Authorization: Bearer $TF" "$B/annonces.php?id=$A" -w " [%{http_code}]\n"
mysql -uroot -N -e "USE campuslost; SELECT COUNT(*) FROM reclamation; SELECT COUNT(*) FROM conversation; SELECT COUNT(*) FROM message;"; ls $D/../api/uploads | wc -l
echo "20. Déconnexion puis jeton réutilisé"; curl -s -X POST -H "Authorization: Bearer $TF" "$B/auth.php?action=deconnexion"; curl -s -H "Authorization: Bearer $TF" "$B/auth.php?action=moi" -w " [%{http_code}]\n"
echo "21. Injection SQL"; curl -s -X POST "$B/auth.php?action=connexion" -d "{\"email\":\"' OR 1=1 -- \",\"motDePasse\":\"x\"}" -w " [%{http_code}]\n"
