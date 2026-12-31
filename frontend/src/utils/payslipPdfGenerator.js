import { jsPDF } from 'jspdf'
import tablePlugin from 'jspdf-autotable'

// The CommonJS build wraps the plugin in a default export.
const autoTable = typeof tablePlugin === 'function' ? tablePlugin : tablePlugin.default

// Helper: Convert number to Indian Rupee Words in formal MNC banking style
export function numberToIndianWords(amount) {
  if (!amount || isNaN(amount)) return 'Zero Rupees Only'
  const num = Math.round(Number(amount))
  if (num === 0) return 'Zero Rupees Only'

  const a = [
    '', 'One ', 'Two ', 'Three ', 'Four ', 'Five ', 'Six ', 'Seven ', 'Eight ', 'Nine ',
    'Ten ', 'Eleven ', 'Twelve ', 'Thirteen ', 'Fourteen ', 'Fifteen ', 'Sixteen ',
    'Seventeen ', 'Eighteen ', 'Nineteen '
  ]
  const b = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety']

  const convertTwoDigits = (n) => {
    if (n < 20) return a[n]
    return b[Math.floor(n / 10)] + ' ' + a[n % 10]
  }

  const convertThreeDigits = (n) => {
    let str = ''
    if (n > 99) {
      str += a[Math.floor(n / 100)] + 'Hundred '
      n %= 100
    }
    if (n > 0) {
      str += convertTwoDigits(n)
    }
    return str
  }

  let crore = Math.floor(num / 10000000)
  let remainder = num % 10000000
  let lakh = Math.floor(remainder / 100000)
  remainder %= 100000
  let thousand = Math.floor(remainder / 1000)
  let hundred = remainder % 1000

  let res = 'Indian Rupees '
  if (crore > 0) res += convertThreeDigits(crore) + 'Crore '
  if (lakh > 0) res += convertThreeDigits(lakh) + 'Lakh '
  if (thousand > 0) res += convertThreeDigits(thousand) + 'Thousand '
  if (hundred > 0) res += convertThreeDigits(hundred)

  return res.trim() + ' Only'
}

const MONTH_NAMES = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
]

export function buildPayslipPdf(slip, employee = {}, org = {}) {
  const month = MONTH_NAMES[slip.month - 1]
  if (!month || !slip.year || slip.netSalary == null) throw new Error('Incomplete payroll record')
  const doc = new jsPDF()
  const money = value => value == null ? '-' : Number(value).toFixed(2)
  const person = employee?.id === slip.employeeId ? employee : null
  const reconciled = slip.payableDays != null && slip.eligibleDays != null
  doc.setFillColor(27, 45, 85)
  doc.rect(0, 0, 210, 32, 'F')
  doc.setTextColor(255)
  doc.setFontSize(17)
  doc.text('Payslip  /  ' + month + ' ' + slip.year, 14, 14)
  doc.setFontSize(10)
  doc.text(String(org?.companyName || org?.name || ''), 14, 23, { maxWidth: 135 })
  doc.text(slip.status || '-', 196, 14, { align: 'right' })
  const table = (head, body, options = {}) => autoTable(doc, {
    startY: doc.lastAutoTable ? doc.lastAutoTable.finalY + 6 : 39,
    head: [head], body, styles: { fontSize: 9, cellPadding: 2.4 },
    headStyles: { fillColor: [48, 86, 132] }, ...options
  })
  table(['Employee', 'Employee number', 'Department'], [[
    slip.employeeName || person?.fullName || '-', slip.employeeNumber || person?.employeeNumber || '-',
    slip.departmentName || person?.department?.name || '-'
  ]])
  table(['Scheduled', 'Eligible', 'Attended', 'Paid leave', 'Payable', 'Unpaid'], [[
    slip.workingDays ?? '-', slip.eligibleDays ?? '-', slip.presentDays ?? '-',
    reconciled ? slip.leaveDays : '-', slip.payableDays ?? '-',
    reconciled ? slip.eligibleDays - slip.payableDays : '-'
  ]])
  table(['Earnings', 'Amount', 'Deductions', 'Amount'], [
    ['Basic pay', money(slip.basicSalary), 'Provident fund', money(slip.pfDeduction)],
    ['House rent allowance', money(slip.hra), 'Professional tax', money(slip.professionalTax)],
    ['Special allowance', money(slip.specialAllowance), 'Income tax', money(slip.incomeTax)],
    ['Other allowances', money(slip.otherAllowances), 'Other deductions', money(slip.otherDeductions)],
    ['Bonus', money(slip.bonus), 'Adjustment', money(slip.deductionsAdjustment)],
    ['Overtime', money(slip.overtimeAmount), '', '']
  ], { columnStyles: { 1: { halign: 'right' }, 3: { halign: 'right' } },
    foot: [['Gross pay', money(slip.grossSalary), 'Total deductions', money(slip.totalDeductions)]] })
  table(['Reimbursements', 'Net pay', 'Currency'], [[money(slip.reimbursements), money(slip.netSalary), slip.currency || '-']])
  if (slip.status === 'PAID') {
    table(['Payment date', 'Payment reference'], [[slip.paidAt?.slice(0, 10) || '-', slip.paymentReference || '-']])
  }
  return doc
}

export function generatePayslipPdf(slip, employee, org) {
  const filename = 'Payslip_' + (slip.id ?? slip.employeeId) + '_' + slip.year + '_' + slip.month + '.pdf'
  buildPayslipPdf(slip, employee, org).save(filename)
  return filename
}
