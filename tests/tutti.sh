#!/bin/bash
# Tutti i test, in gruppi paralleli. Esce con 1 se qualcosa fallisce.
set -o pipefail
cd "$(dirname "$0")/.." || exit 1
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
[ -d .godot ] || "$G" --headless --path . --import >/dev/null 2>&1
lancia() { tools/con_tempo.sh 60 "$G" --headless --path . --script "res://tests/$1.gd" ${2:+-- $2} 2>&1 | grep -vE '^Godot|^$'; return "${PIPESTATUS[0]}"; }
pid=()
python3 -m unittest -b tests/test_telefono.py 2>&1 | grep -E '^(FAIL|ERROR|Ran|OK)' & pid+=($!)
lancia esegui_test_vista & pid+=($!)
lancia esegui_test_grafica & pid+=($!)
lancia esegui_test_invarianti & pid+=($!)
lancia esegui_test_vista_storia "t_storia_intera_nega" & pid+=($!)
lancia esegui_test_vista_storia "t_storia_intera_confessa" & pid+=($!)
lancia esegui_test_vista_storia "t_storia_intera_tradisce t_salvataggio_di_prima" & pid+=($!)
lancia esegui_test_livelli "t_tre_livelli t_difficile_e_il_copione t_perdona_la_contraddizione t_perdona_il_segreto t_perdona_il_giornale t_perdona_il_tempo_scaduto t_risposta_buona_non_consuma t_ogni_capitolo_ricomincia t_giudice_ripete_la_frase t_rovere_perdona_l_accusa t_tempo t_salvataggi t_ripensaci_sta_nel_foglio" & pid+=($!)
lancia esegui_test_livelli "t_scelta t_scelta_nello_schermo t_scelta_non_cancella t_ripasso t_rileggi t_finali_nascosti" & pid+=($!)
lancia esegui_test_vista_storia "t_pagine_nello_schermo" & pid+=($!)
lancia esegui_test_vista_storia "t_memoria t_memoria_rovinata t_ripresa_a_meta t_segni_nascosti t_senza_tempo t_titolo t_ricomincia_chiede_conferma t_finali_segnati t_neretto t_testata t_invito_visibile t_doppio_tocco t_dito_sul_pulsante t_ridimensiona t_salvataggio_sicuro t_tasto_indietro t_verbale_spiega" & pid+=($!)
lancia esegui_test "t_esiste_sempre_risposta_sicura" & pid+=($!)
lancia esegui_test "t_trappole_spiegabili t_stesso_seme_stessa_partita t_casi_generati_validi" & pid+=($!)
lancia esegui_test "t_dati_validi t_dati_rotti_segnalati t_mondi_rispettano_regole t_risposta_restringe t_contraddizione_da_segno_e_non_vale t_contraddizione_tra_fatti_diversi t_silenzio t_tre_segni_crollo t_esclusione_scopre_segreto t_prova_smentisce t_prova_cita_tutte_le_frasi t_prova_combacia t_stato_non_mutato t_risposta_dopo_la_fine" & pid+=($!)
lancia esegui_test_storia "t_sempre_una_risposta_sicura" & pid+=($!)
lancia esegui_test_storia "t_domande_della_stanza_giusta" & pid+=($!)
lancia esegui_test_storia "t_giudice_sempre_onesto" & pid+=($!)
lancia esegui_test_storia "t_sei_finali_giocati t_varianti_dei_finali t_quaglia_rilegge_il_vero" & pid+=($!)
lancia esegui_test_storia "t_partite_vere_valide" & pid+=($!)
lancia esegui_test_storia "t_copione_valido t_dati_aggiornati t_battute_tutte_presenti t_ancora_come_nel_copione t_contraddice_un_capitolo_prima t_giornale_smentisce t_contessa t_segreto_nuovo_chiude t_segreto_vecchio_non_chiude t_undici_persone_e_casa t_undici_persone_e_mezzo t_undici_non_scopre_il_museo t_bivio t_segni_e_partenza_dal_giudice t_tabella_dei_finali t_porta_quando_si_chiede t_porta_dove_porta t_porta_riga_del_finale t_contesto t_confronto_giusto t_confronto_accusa_tutto t_confronto_tace t_partita_valida t_partita_rovinata t_stato_mai_mutato" & pid+=($!)
esito=0
for p in "${pid[@]}"; do wait "$p" || esito=1; done
exit $esito
