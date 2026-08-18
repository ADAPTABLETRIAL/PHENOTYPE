/* jenner-check autoexec for t001_check_macros
   options obs=100; caps input rows for the captured run */
options obs=100;

/* This repo ships only the macro library + a %main driver against a
   real PCORnet CDM datamart (no sample data included by the author).
   Point cdm/outlib at Jenner's WORK area and build small, fully
   synthetic CDM tables in the shape the checkAge/checkDx/checkPx/
   checkNDC/checkCUI/checkLab macros (copied verbatim below) expect. */
%let cdm_path = %sysfunc(pathname(work));
libname cdm "&cdm_path";
libname outlib "&cdm_path";

/* ---- Mock PCORnet CDM v3.0 tables (fully synthetic) ----
   20 fake patients, fake dates. Diagnosis/procedure/drug CODES are
   drawn verbatim from this repo's own %let code lists (public
   ICD-9-CM / ICD-10-CM / CPT / NDC / RxNorm vocabularies) -- not from
   any patient record. */

data cdm.demographic;
  length patid $10 birth_date 8;
  format birth_date date9.;
  input patid $ birth_date :date9.;
  datalines;
P00001 15MAR1970
P00002 22JUL1955
P00003 03JAN1948
P00004 19SEP1990
P00005 27FEB1962
P00006 11NOV1975
P00007 30APR1940
P00008 14AUG1988
P00009 05DEC1952
P00010 21JUN1999
;
run;

data cdm.diagnosis;
  length patid $10 dx_type $2 dx $10 admit_date 8;
  format admit_date date9.;
  input patid $ dx_type $ dx $ admit_date :date9.;
  datalines;
P00001 09 41001 05MAR2014
P00002 09 41011 03AUG2014
P00003 10 I2110 11FEB2014
P00004 09 4110 15MAY2014
;
run;

data cdm.procedures;
  length patid $10 px_type $2 px $10 px_date 8;
  format px_date date9.;
  input patid $ px_type $ px $ px_date :date9.;
  datalines;
P00005 HC 92920 20JAN2014
P00006 HC 92921 03FEB2014
P00007 09 3601 17MAR2014
;
run;

data cdm.dispensing;
  length patid $10 ndc $11 dispense_date 8;
  format dispense_date date9.;
  input patid $ ndc $ dispense_date :date9.;
  datalines;
P00008 00056016801 05AUG2015
P00009 00056016870 12SEP2015
;
run;

data cdm.prescribing;
  length patid $10 rxnorm_cui $10 rx_order_date 8;
  format rx_order_date date9.;
  input patid $ rxnorm_cui $ rx_order_date :date9.;
  datalines;
P00010 11289 20AUG2015
P00001 114194 25AUG2015
;
run;

data cdm.lab_result_cm;
  length patid $10 lab_name $20 result_unit $10 result_qual $10 result_date 8 result_num 8;
  format result_date date9.;
  input patid $ lab_name $ result_unit $ result_num result_date :date9.;
  datalines;
P00002 CREATININE MG/DL 1.8 10JUL2015
P00003 CREATININE MG/DL 1.2 10JUL2015
;
run;

/* checkNDC/checkCUI/checkLab branch on these; the empty dataset they
   fall back to when a table is unavailable */
data empty;
  set cdm.demographic(keep=patid obs=0);
run;
