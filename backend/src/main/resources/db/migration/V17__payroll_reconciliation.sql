-- Historical slips retain their original counters; there is no reliable way to infer missing days.
ALTER TABLE payroll_slips ADD COLUMN IF NOT EXISTS payable_days numeric(5,1);
ALTER TABLE payroll_slips ADD COLUMN IF NOT EXISTS eligible_days integer;
ALTER TABLE payroll_slips ADD COLUMN IF NOT EXISTS salary_basis numeric(14,2);
