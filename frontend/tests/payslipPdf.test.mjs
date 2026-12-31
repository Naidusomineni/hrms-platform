import test from 'node:test'
import assert from 'node:assert/strict'
import { buildPayslipPdf } from '../src/utils/payslipPdfGenerator.js'

test('saved payroll amounts, employee and payment reference survive PDF generation', () => {
  const slip = {
    employeeId: 4, employeeName: 'QA Employee', employeeNumber: 'QA004',
    year: 2026, month: 2, currency: 'INR', status: 'PAID',
    grossSalary: 57100, totalDeductions: 6470, reimbursements: 200, netSalary: 50830,
    paidAt: '2026-03-01T10:15:00', paymentReference: 'QA-TEST',
    workingDays: 20, eligibleDays: 20, payableDays: 19.5, leaveDays: 1
  }
  const doc = buildPayslipPdf(slip)
  assert.equal(doc.getNumberOfPages(), 1)
  const pdf = doc.output()
  for (const field of ['February 2026', 'QA Employee', 'QA004', '57100.00', '6470.00',
    '200.00', '50830.00', 'QA-TEST', '2026-03-01', '19.5', '0.5']) {
    assert.ok(pdf.includes(field), field)
  }
})

test('zero net pay is preserved and an unrelated employee cannot supply identity', () => {
  const pdf = buildPayslipPdf({
    employeeId: 1, month: 2, year: 2026, netSalary: 0,
    status: 'APPROVED', paymentReference: 'UNCONFIRMED'
  }, { id: 2, fullName: 'Wrong Employee' }).output()
  assert.match(pdf, /0\.00/)
  assert.doesNotMatch(pdf, /Wrong Employee|UNCONFIRMED|HDFC/)
  assert.throws(() => buildPayslipPdf({ year: 2026, month: 2 }), /Incomplete/)
})
