%macro checkAge(outds, agedt, agecheck);

    proc sql;
        create table &outds as
        select distinct cdm_dem.patid
        from cdm.demographic cdm_dem
        where floor((intck('month', cdm_dem.birth_date, &agedt) - (day(&agedt) < day(cdm_dem.birth_date))) / 12) &agecheck
        order by cdm_dem.patid;
    quit;

%mend;

%macro checkDx(outds, fromdt, todt, codetype, codelist);

    proc sql;
        create table &outds as
        select distinct cdm_dx.patid
        from cdm.diagnosis cdm_dx
        where
            cdm_dx.admit_date between &fromdt and &todt and
            cdm_dx.dx_type = "&codetype" and
            compress(cdm_dx.dx, '.') in (&codelist)
        order by cdm_dx.patid;
    quit;

%mend;

%macro checkPx(outds, fromdt, todt, codetype, codelist);

    %if &codetype = C4HC %then
        %let codetype = %str("C2", "C3", "C4", "HC", "H3", "CH");
    %else
        %let codetype = %str("&codetype");

    proc sql;
        create table &outds as
        select distinct cdm_px.patid
        from cdm.procedures cdm_px
        where
            cdm_px.px_date between &fromdt and &todt and
            cdm_px.px_type in (&codetype) and
            compress(cdm_px.px, '.') in (&codelist)
        order by cdm_px.patid;
    quit;

%mend;

%macro checkNDC(outds, fromdt, todt, codelist);

    %if %upcase(&has_dispensing) = Y %then %do;
        proc sql;
            create table &outds as
            select distinct cdm_rx.patid
            from cdm.dispensing cdm_rx
            where
                cdm_rx.dispense_date between &fromdt and &todt and
                cdm_rx.ndc in (&codelist)
            order by cdm_rx.patid;
        quit;
    %end;
    %else %do;
        data &outds;
            set empty;
        run;
    %end;

%mend;

%macro checkCUI(outds, fromdt, todt, codelist);

    %if %upcase(&has_prescribing) = Y %then %do;
        proc sql;
            create table &outds as
            select distinct cdm_rx.patid
            from cdm.prescribing cdm_rx
            where
                cdm_rx.rx_order_date between &fromdt and &todt and
                cdm_rx.rxnorm_cui in (&codelist)
            order by cdm_rx.patid;
        quit;
    %end;
    %else %do;
        data &outds;
            set empty;
        run;
    %end;

%mend;

%macro checkLab(outds, fromdt, todt, labname, labunit, valuetype, valuecheck);

    %if %upcase(&valuetype) = QUAL %then
        %let valuevar = result_qual;
    %else %if %upcase(&valuetype) = NUM %then
        %let valuevar = result_num;
    %else
        %put ERROR: Incorrect valuetype specified. Must be either QUAL or NUM.;

    %if %upcase(&has_lab_result_cm) = Y %then %do;
        proc sql;
            create table &outds as
            select distinct cdm_lab.patid
            from cdm.lab_result_cm cdm_lab
            where
                cdm_lab.result_date between &fromdt and &todt and
                cdm_lab.lab_name = "&labname" and
                cdm_lab.result_unit = "&labunit" and
                &valuevar &valuecheck
            order by cdm_lab.patid;
        quit;
    %end;
    %else %do;
        data &outds;
            set empty;
        run;
    %end;

%mend;

/* jenner-check caller: exercises each of the six CDM selection macros
   above (unmodified, copied verbatim from adaptable_phenotype_cdm.sas)
   the way adaptable_phenotype_cdm.sas's %main does -- one representative
   call per macro, against the mock CDM tables built in autoexec.sas.
   Diagnosis/procedure/drug CODES below are copied from this repo's own
   %let code lists (public ICD-9/ICD-10/NDC/RxNorm vocabularies). */

/* Eligibility: Age >= 18 as of 31DEC2015 (mirrors %main's eligAge18 call) */
%checkAge(
    eligAge18,
    '31DEC2015'd,
    %str(>= 18)
)

/* ASCVD: Prior MI, ICD-9-CM (mirrors %main's eligPriorMI_I9 call) */
%checkDx(
    eligPriorMI_I9,
    '01JAN2010'd,
    '31DEC2015'd,
    09,
    %str('41001', '41011', '412')
)

/* ASCVD: Prior PCI, CPT/HCPCS (mirrors %main's eligPriorPCI_C4HC call) */
%checkPx(
    eligPriorPCI_C4HC,
    '01JAN2010'd,
    '31DEC2015'd,
    C4HC,
    %str('92920', '92921', '92928')
)

/* Medication: Warfarin, NDC (mirrors %main's medWarfarin_NDC call) */
%let has_dispensing = Y;
%checkNDC(
    medWarfarin_NDC,
    '01JUL2015'd,
    '31DEC2015'd,
    %str('00056016801', '00056016870')
)

/* Medication: Warfarin, RxNorm CUI (mirrors %main's medWarfarin_CUI call) */
%let has_prescribing = Y;
%checkCUI(
    medWarfarin_CUI,
    '01JUL2015'd,
    '31DEC2015'd,
    %str('11289', '114194')
)

/* Enrichment: Creatinine >= 1.5 mg/dL (mirrors %main's enrichCreat_MG call) */
%let has_lab_result_cm = Y;
%checkLab(
    enrichCreat_MG,
    '01JUL2015'd,
    '31DEC2015'd,
    CREATININE,
    %str(MG/DL),
    NUM,
    %str(>= 1.5)
)

proc print data=eligAge18 label; title "Age >= 18 (checkAge)"; run;
proc print data=eligPriorMI_I9 label; title "Prior MI, ICD-9 (checkDx)"; run;
proc print data=eligPriorPCI_C4HC label; title "Prior PCI, CPT/HCPCS (checkPx)"; run;
proc print data=medWarfarin_NDC label; title "Warfarin by NDC (checkNDC)"; run;
proc print data=medWarfarin_CUI label; title "Warfarin by RxNorm CUI (checkCUI)"; run;
proc print data=enrichCreat_MG label; title "Creatinine >= 1.5 mg/dL (checkLab)"; run;
