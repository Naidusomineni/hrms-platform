import React, { useEffect, useMemo } from 'react'
import { useForm } from 'react-hook-form'
import { yupResolver } from '@hookform/resolvers/yup'
import * as yup from 'yup'
import { useNavigate, useParams } from 'react-router-dom'
import { employeeAPI } from '../../../api/employeeAPI'
import { departmentAPI } from '../../../api/departmentAPI'
import { Input, Select, Button, Card, CardHeader, CardBody, Spinner, Alert } from '../../../components/common'
import { ArrowLeft, Save, User, Briefcase, MapPin, Heart, CreditCard } from 'lucide-react'
import toast from 'react-hot-toast'
import { useState } from 'react'

const schema = (isEdit) => yup.object({
  firstName: yup.string().trim().required('First name is required').min(2, 'First name must be at least 2 characters').max(50),
  lastName:  yup.string().trim().required('Last name is required').min(2, 'Last name must be at least 2 characters').max(50),
  email:     yup.string().trim().email('Please enter a valid email address').required('Email is required'),
  phoneNumber: yup.string().nullable(true).transform(v => (v === '' ? null : v)).test('phone-format', 'Phone number must be 10-15 digits', val => !val || /^[0-9]{10,15}$/.test(val)),
  emergencyContactPhone: yup.string().nullable(true).transform(v => (v === '' ? null : v)).test('phone-format', 'Emergency contact phone must be 10-15 digits', val => !val || /^[0-9]{10,15}$/.test(val)),
  panNumber: yup.string().nullable(true).transform(v => (v === '' ? null : v.toUpperCase())).test('pan-format', 'PAN must be 10 characters alphanumeric (e.g. ABCDE1234F)', val => !val || /^[A-Z]{5}[0-9]{4}[A-Z]{1}$/.test(val)),
  pincode: yup.string().nullable(true).transform(v => (v === '' ? null : v)).test('pincode-format', 'Pincode must be 5-6 digits', val => !val || /^[0-9]{5,6}$/.test(val)),
  designation: yup.string().trim().required('Designation is required'),
  dateOfJoining: yup.string().required('Date of joining is required'),
  employmentStatus: yup.string().required('Status is required'),
  salary: yup.number().transform((val, orig) => orig === '' ? null : val).typeError('Salary must be a number').min(0, 'Salary must be zero or more').nullable(true),
  password: yup.string().nullable().transform(v => v === '' ? null : v)
    .test('required-password', 'Enter a temporary password', v => isEdit || !!v)
    .test('strength', 'Use 8 to 64 characters with uppercase, lowercase, a number and a symbol (@#$%^&+=!._-)',
      v => !v || /^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*[@#$%^&+=!._-]).{8,64}$/.test(v)),
})

const Section = ({ icon: Icon, title, children }) => (
  <Card>
    <CardHeader>
      <div className="flex items-center gap-2.5">
        <div className="p-2 bg-primary-50 rounded-lg"><Icon size={16} className="text-primary-600" /></div>
        <h3 className="font-bold text-slate-700">{title}</h3>
      </div>
    </CardHeader>
    <CardBody><div className="grid grid-cols-1 md:grid-cols-2 gap-5">{children}</div></CardBody>
  </Card>
)

const EmployeeFormPage = () => {
  const { id } = useParams()
  const isEdit = Boolean(id)
  const navigate = useNavigate()
  const [loadFailed, setLoadFailed] = useState(false)
  const [departmentsFailed, setDepartmentsFailed] = useState(false)
  const [attempt, retry] = useState(0)
  const [departments, setDepartments] = useState([])
  const [loading, setLoading] = useState(false)
  const [fetchingEmp, setFetchingEmp] = useState(isEdit)

  const validationSchema = useMemo(() => schema(isEdit), [isEdit])

  const { register, handleSubmit, setValue, reset, setError, setFocus, formState: { errors, isSubmitting } } = useForm({
    resolver: yupResolver(validationSchema),
    defaultValues: { firstName: '', lastName: '', email: '', phoneNumber: '', employmentStatus: 'PROBATION', shiftType: 'MORNING', country: 'India' }
  })

  const loadDepartments = async () => {
    try {
      const response = await departmentAPI.getAll()
      const list = response.data.data?.content ?? response.data.data
      if (!Array.isArray(list)) throw new Error('Invalid department list')
      setDepartments(list)
      setDepartmentsFailed(false)
    } catch {
      setDepartmentsFailed(true)
    }
  }

  useEffect(() => {
    setLoadFailed(false)
    loadDepartments()

    if (isEdit) {
      setFetchingEmp(true)
      employeeAPI.getById(id).then(r => {
        const emp = r.data.data
        const fields = ['firstName','lastName','email','phoneNumber','dateOfBirth','gender','address','city','state',
          'pincode','country','designation','jobTitle','employmentStatus','shiftType','salary','bankAccountNumber',
          'bankName','ifscCode','panNumber','emergencyContactName','emergencyContactPhone','emergencyContactRelation']
        fields.forEach(f => { if (emp[f] != null) setValue(f, emp[f]) })
        if (emp.dateOfJoining) setValue('dateOfJoining', emp.dateOfJoining)
        if (emp.departmentId) setValue('departmentId', String(emp.departmentId))
        if (emp.managerId) setValue('managerId', String(emp.managerId))
      }).catch(() => setLoadFailed(true))
        .finally(() => setFetchingEmp(false))
    } else {
      reset({ firstName: '', lastName: '', email: '', phoneNumber: '', employmentStatus: 'PROBATION', shiftType: 'MORNING', country: 'India' })
    }
  }, [id, isEdit, attempt])

  const onSubmit = async (data) => {
    try {
      if (isEdit) {
        await employeeAPI.update(id, data)
        toast.success('Employee updated successfully')
        navigate(`/employees/${id}`)
      } else {
        const res = await employeeAPI.create(data)
        toast.success('Employee created successfully')
        navigate(`/employees/${res.data.data.id}`)
      }
    } catch (err) {
      const response = err.response?.data
      const errors = response?.data
      if ((response?.message?.includes('Validation') || response?.message === 'Validation failed') && errors && typeof errors === 'object') {
        Object.entries(errors).forEach(([field, message]) => {
          setError(field, { type: 'server', message })
        })
        toast.error(response?.message || 'Please fix the highlighted fields')
        return
      }
      const msg = typeof errors === 'string' ? errors : (response?.message || err.userFriendlyMessage)
      toast.error(msg || 'Failed to save employee')
    }
  }

  if (loadFailed) return <div role="alert" className="card p-6">Employee details could not be loaded. <button className="underline" onClick={() => retry(v => v + 1)}>Try again</button></div>
  if (fetchingEmp) return <div className="flex justify-center py-20"><Spinner size="lg" /></div>

  return (
    <div className="max-w-4xl mx-auto space-y-6 animate-fade-in">
      <div className="flex items-center gap-4">
        <button aria-label="Back to directory" onClick={() => navigate('/employees')} className="p-2 rounded-xl hover:bg-slate-100 text-slate-500 transition-colors">
          <ArrowLeft size={20} />
        </button>
        <div>
          <h2 className="text-2xl font-black text-slate-900">{isEdit ? 'Edit Employee' : 'Add New Employee'}</h2>
          <p className="text-sm text-slate-400 mt-0.5">{isEdit ? 'Update employee information' : 'Fill in the details to create a new employee account'}</p>
        </div>
      </div>

      <form onSubmit={handleSubmit(onSubmit)} noValidate autoComplete="off" className="space-y-6">
        {!isEdit && (
          <div className="rounded-xl border border-blue-200 bg-blue-50 p-4 text-sm text-blue-950">
            <strong>Set up employee access</strong>
            <p className="mt-1">Enter the required personal and employment details. The work email is the sign-in address. Share the temporary password securely. The employee will change it at first sign-in.</p>
          </div>
        )}
        {departmentsFailed && <p role="alert" className="text-amber-800">Departments could not be loaded. <button type="button" className="underline" onClick={loadDepartments}>Retry</button></p>}
        {Object.keys(errors).length > 0 && (
          <div role="alert" className="rounded-xl bg-red-50 p-4 text-sm text-red-800">
            <strong>Check {Object.keys(errors).length} {Object.keys(errors).length === 1 ? 'field' : 'fields'} before saving</strong>
            <ul>{Object.entries(errors).map(([key, error]) => <li key={key}>
              <button type="button" className="text-left underline py-1" onClick={() => setFocus(key)}>{error.message}</button>
            </li>)}</ul>
          </div>
        )}
        <Section icon={User} title="Personal Information">
          <Input {...register('firstName')} label="First Name" placeholder="John" autoComplete="off" error={errors.firstName?.message} required />
          <Input {...register('lastName')} label="Last Name" placeholder="Doe" autoComplete="off" error={errors.lastName?.message} required />
          <Input {...register('email')} label="Email" type="email" placeholder="john@company.com" autoComplete="off" error={errors.email?.message} required />
          <Input {...register('phoneNumber')} label="Phone Number" placeholder="9876543210" error={errors.phoneNumber?.message} />
          <Input {...register('dateOfBirth', { setValueAs: v => v === '' ? undefined : v })} label="Date of Birth" type="date" />
          <Select {...register('gender', { setValueAs: v => v === '' ? undefined : v })} label="Gender">
            <option value="">Select gender</option>
            <option value="MALE">Male</option>
            <option value="FEMALE">Female</option>
            <option value="OTHER">Other</option>
            <option value="PREFER_NOT_TO_SAY">Prefer not to say</option>
          </Select>
        </Section>

        <Section icon={MapPin} title="Address">
          <div className="md:col-span-2"><Input {...register('address')} label="Street Address" placeholder="123 Main Street" error={errors.address?.message} /></div>
          <Input {...register('city')} label="City" placeholder="Mumbai" error={errors.city?.message} />
          <Input {...register('state')} label="State" placeholder="Maharashtra" error={errors.state?.message} />
          <Input {...register('pincode')} label="Pincode" placeholder="400001" error={errors.pincode?.message} />
          <Input {...register('country')} label="Country" placeholder="India" error={errors.country?.message} />
        </Section>

        <Section icon={Briefcase} title="Employment Details">
          <Input {...register('designation')} label="Designation" placeholder="Senior Software Engineer" error={errors.designation?.message} required />
          <Input {...register('jobTitle')} label="Job Title" placeholder="Backend Developer" error={errors.jobTitle?.message} />
          <Input {...register('dateOfJoining')} label="Date of Joining" type="date" error={errors.dateOfJoining?.message} required />
          <Select {...register('employmentStatus')} label="Status" error={errors.employmentStatus?.message} required>
            {['PROBATION','ACTIVE','INACTIVE','ON_LEAVE','NOTICE_PERIOD','TERMINATED','RESIGNED'].map(s => (
              <option key={s} value={s}>{s.replace('_',' ')}</option>
            ))}
          </Select>
          <Select {...register('shiftType')} label="Shift" error={errors.shiftType?.message}>
            {['MORNING','AFTERNOON','NIGHT','FLEXIBLE','ROTATIONAL'].map(s => (
              <option key={s} value={s}>{s}</option>
            ))}
          </Select>
          <Select {...register('departmentId', { setValueAs: v => v === '' ? undefined : Number(v) })} label="Department" error={errors.departmentId?.message}>
            <option value="">Unassigned</option>
            {departments.map(d => <option key={d.id} value={d.id}>{d.name}</option>)}
          </Select>
          <Input {...register('salary', { setValueAs: v => v === '' ? undefined : Number(v) })} label="Monthly Salary (₹)" type="number" placeholder="75000" error={errors.salary?.message} />
          <Input
            {...register('password')}
            label={isEdit ? "Reset Login Password (Optional)" : "Login Password"}
            type="password"
            autoComplete="new-password"
            placeholder={isEdit ? "Leave blank to keep existing password" : "Temporary password"}
            helperText={isEdit ? "Enter a new password only if you need to reset the employee's login credentials" : "8–64 characters with upper and lowercase letters, a number and a symbol (@#$%^&+=!._-)"}
            error={errors.password?.message}
            required={!isEdit}
          />
        </Section>

        <Section icon={CreditCard} title="Bank & Tax Details">
          <Input {...register('bankAccountNumber')} label="Bank Account Number" placeholder="1234567890" error={errors.bankAccountNumber?.message} />
          <Input {...register('bankName')} label="Bank Name" placeholder="HDFC Bank" error={errors.bankName?.message} />
          <Input {...register('ifscCode')} label="IFSC Code" placeholder="HDFC0001234" error={errors.ifscCode?.message} />
          <Input {...register('panNumber')} label="PAN Number" placeholder="ABCDE1234F" error={errors.panNumber?.message} />
        </Section>

        <Section icon={Heart} title="Emergency Contact">
          <Input {...register('emergencyContactName')} label="Contact Name" placeholder="Jane Doe" error={errors.emergencyContactName?.message} />
          <Input {...register('emergencyContactPhone')} label="Contact Phone" placeholder="9876543210" error={errors.emergencyContactPhone?.message} />
          <div className="md:col-span-2">
            <Input {...register('emergencyContactRelation')} label="Relationship" placeholder="Spouse, Parent, Sibling…" error={errors.emergencyContactRelation?.message} />
          </div>
        </Section>

        <div className="flex items-center justify-end gap-3 pb-4">
          <Button type="button" variant="secondary" onClick={() => navigate(-1)}>Cancel</Button>
          <Button type="submit" variant="primary" loading={isSubmitting}>
            <Save size={15} />{isEdit ? 'Save Changes' : 'Create Employee'}
          </Button>
        </div>
      </form>
    </div>
  )
}
export default EmployeeFormPage
