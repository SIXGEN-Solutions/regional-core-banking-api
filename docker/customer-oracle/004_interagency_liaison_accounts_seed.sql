-- REGIONAL CORE BANKING API - Oracle Free MOCK ONLY
-- Baseline: feat/payment-orchestration-worflow @ 776f0f605aec9bf80826f1629f0eda34cc3e665b
-- 20 synthetic inter-agency liaison accounts. Never run against a banking database.
-- Additive and rerunnable: existing customers, accounts and balances are not updated.
-- A conflicting or inactive account causes a rollback rather than silent reactivation.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF

ALTER SESSION SET CONTAINER = FREEPDB1;

-- BKCOM.CLI is mandatory and references BKCLI.CLI.
-- 0401005 is a synthetic owner consistent with the existing mock NCP convention.
MERGE INTO REGIONAL_MOCK.BKCLI t
USING (SELECT '0401005' CLI FROM dual) s
ON (t.CLI = s.CLI)
WHEN NOT MATCHED THEN
    INSERT (CLI, NOMREST)
    VALUES (s.CLI, 'COMPTES DE LIAISON - MOCK');

-- Synthetic balance for debit/credit tests only; not a banking rule.
-- New rows start at 10000000; subsequent executions preserve their balances.
MERGE INTO REGIONAL_MOCK.BKCOM t
USING (
    SELECT TO_CHAR(LEVEL, 'FM00000') AGE,
           '04010051051' NCP,
           '22' CLC
    FROM dual
    CONNECT BY LEVEL <= 20
) s
ON (t.AGE = s.AGE AND t.NCP = s.NCP AND t.CLC = s.CLC)
WHEN NOT MATCHED THEN
    INSERT (AGE, NCP, CLC, CLI, DEV, IFE, CFE, SIN, MINDS, INTI, DOU, TYP)
    VALUES (s.AGE, s.NCP, s.CLC, '0401005', '001', 'N', 'N',
            10000000, 0, 'COMPTE DE LIAISON - MOCK ' || s.AGE,
            DATE '2026-01-01', '105');

-- Validate all 20 exact keys and their active state.
-- Reject ambiguous active AGE/NCP matches because the API also looks up
-- accounts by branch and NCP without the check digit.
DECLARE
    v_valid NUMBER;
    v_active NUMBER;
BEGIN
    SELECT COUNT(*)
      INTO v_valid
      FROM REGIONAL_MOCK.BKCOM
     WHERE AGE IN (SELECT TO_CHAR(LEVEL, 'FM00000') FROM dual CONNECT BY LEVEL <= 20)
       AND NCP = '04010051051'
       AND CLC = '22'
       AND CLI = '0401005'
       AND DEV = '001'
       AND IFE = 'N'
       AND CFE = 'N';

    SELECT COUNT(*)
      INTO v_active
      FROM REGIONAL_MOCK.BKCOM
     WHERE TRIM(AGE) IN (SELECT TO_CHAR(LEVEL, 'FM00000') FROM dual CONNECT BY LEVEL <= 20)
       AND TRIM(NCP) = '04010051051'
       AND TRIM(IFE) = 'N'
       AND TRIM(CFE) = 'N';

    IF v_valid <> 20 OR v_active <> 20 THEN
        RAISE_APPLICATION_ERROR(-20001,
            'Liaison mock: expected 20 exact active accounts without ambiguity. Exact='
            || v_valid || ', active=' || v_active);
    END IF;
END;
/

COMMIT;

SELECT AGE, NCP, CLC, CLI, DEV, IFE, CFE, SIN
FROM REGIONAL_MOCK.BKCOM
WHERE AGE IN (SELECT TO_CHAR(LEVEL, 'FM00000') FROM dual CONNECT BY LEVEL <= 20)
  AND NCP = '04010051051'
  AND CLC = '22'
ORDER BY AGE;

SELECT COUNT(*) AS ACTIVE_LIAISON_ACCOUNTS
FROM REGIONAL_MOCK.BKCOM
WHERE AGE IN (SELECT TO_CHAR(LEVEL, 'FM00000') FROM dual CONNECT BY LEVEL <= 20)
  AND NCP = '04010051051'
  AND CLC = '22'
  AND IFE = 'N'
  AND CFE = 'N';
