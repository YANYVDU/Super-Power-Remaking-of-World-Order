--==========================================================================================================================
-- Super Power V11: diplomacy responses for Trade Agreement and Non-Aggression Pact AI offers
--==========================================================================================================================
-- CvGame::GetDiploResponse() resolves a RESPONSE_* key through Diplomacy_Responses and
-- joins the matching localized tag. Without these rows GetDiploTextFromTag() returns an
-- empty string and the AI leader shows no dialogue when proposing either agreement.
--
-- The two base keys remain as a fallback. The offer messages normally use the
-- *_<ATTITUDE> keys below, selected in CvDiplomacyAI from the AI's public approach
-- toward the other civ (AFRAID, FRIENDLY, HOSTILE; GUARDED and the war-face fallback
-- resolve to NEUTRAL). Each attitude has three numbered localized lines.
INSERT OR REPLACE INTO Diplomacy_Responses (LeaderType, ResponseType, Response, Bias)
VALUES ('GENERIC', 'RESPONSE_TRADE_AGREEMENT_OFFER', 'TXT_KEY_RESPONSE_TRADE_AGREEMENT_OFFER', 1),
       ('GENERIC', 'RESPONSE_NON_AGGRESSION_PACT_OFFER', 'TXT_KEY_RESPONSE_NON_AGGRESSION_PACT_OFFER', 1);

INSERT OR REPLACE INTO Diplomacy_Responses (LeaderType, ResponseType, Response, Bias)
VALUES
       ('GENERIC', 'RESPONSE_TRADE_AGREEMENT_OFFER_AFRAID', 'TXT_KEY_RESPONSE_TRADE_AGREEMENT_OFFER_AFRAID%', 1),
       ('GENERIC', 'RESPONSE_TRADE_AGREEMENT_OFFER_FRIENDLY', 'TXT_KEY_RESPONSE_TRADE_AGREEMENT_OFFER_FRIENDLY%', 1),
       ('GENERIC', 'RESPONSE_TRADE_AGREEMENT_OFFER_NEUTRAL', 'TXT_KEY_RESPONSE_TRADE_AGREEMENT_OFFER_NEUTRAL%', 1),
       ('GENERIC', 'RESPONSE_TRADE_AGREEMENT_OFFER_HOSTILE', 'TXT_KEY_RESPONSE_TRADE_AGREEMENT_OFFER_HOSTILE%', 1),
       ('GENERIC', 'RESPONSE_NON_AGGRESSION_PACT_OFFER_AFRAID', 'TXT_KEY_RESPONSE_NON_AGGRESSION_PACT_OFFER_AFRAID%', 1),
       ('GENERIC', 'RESPONSE_NON_AGGRESSION_PACT_OFFER_FRIENDLY', 'TXT_KEY_RESPONSE_NON_AGGRESSION_PACT_OFFER_FRIENDLY%', 1),
       ('GENERIC', 'RESPONSE_NON_AGGRESSION_PACT_OFFER_NEUTRAL', 'TXT_KEY_RESPONSE_NON_AGGRESSION_PACT_OFFER_NEUTRAL%', 1),
       ('GENERIC', 'RESPONSE_NON_AGGRESSION_PACT_OFFER_HOSTILE', 'TXT_KEY_RESPONSE_NON_AGGRESSION_PACT_OFFER_HOSTILE%', 1);

-- Stfu.sql (MPDLL) populates Responses before this file runs; register the new
-- response types here so the Diplomacy STFU system can also route them.
INSERT OR IGNORE INTO Responses (Type)
VALUES
       ('RESPONSE_TRADE_AGREEMENT_OFFER'),
       ('RESPONSE_NON_AGGRESSION_PACT_OFFER'),
       ('RESPONSE_TRADE_AGREEMENT_OFFER_AFRAID'),
       ('RESPONSE_TRADE_AGREEMENT_OFFER_FRIENDLY'),
       ('RESPONSE_TRADE_AGREEMENT_OFFER_NEUTRAL'),
       ('RESPONSE_TRADE_AGREEMENT_OFFER_HOSTILE'),
       ('RESPONSE_NON_AGGRESSION_PACT_OFFER_AFRAID'),
       ('RESPONSE_NON_AGGRESSION_PACT_OFFER_FRIENDLY'),
       ('RESPONSE_NON_AGGRESSION_PACT_OFFER_NEUTRAL'),
       ('RESPONSE_NON_AGGRESSION_PACT_OFFER_HOSTILE');
