export type MemberProfile = {
  id: string
  fullName: string
  membershipNumber: string
  email: string
  phone: string
  gender: string
  dateOfBirth: string
  nationalId: string
  address: string
  district: string
  occupation: string
  category: string
  status: string
  joinedAt: string
  avatarUrl: string
  nextOfKinName: string
  nextOfKinRelationship: string
  nextOfKinPhone: string
  nextOfKinAddress: string
  role: 'member' | 'admin'
}

export type Transaction = {
  id: string
  type: string
  description: string
  date: string
  amount: number
  reference: string
}

export type MemberRow = {
  id: string
  fullName: string
  membershipNumber: string
  email: string
  phone: string
  status: string
  joinedAt: string
  savings: number
}

export const initialProfile: MemberProfile = {
  id: 'preview-member',
  fullName: 'Amara Nanyonga',
  membershipNumber: 'EV-2024-00842',
  email: 'amara.nanyonga@email.com',
  phone: '+256 772 840 192',
  gender: 'Female',
  dateOfBirth: '1992-06-14',
  nationalId: 'CM92061408Z4R',
  address: 'Plot 18, Kira Road',
  district: 'Kampala',
  occupation: 'Small business owner',
  category: 'Standard',
  status: 'Active',
  joinedAt: '2022-08-16',
  avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=160&q=85',
  nextOfKinName: 'Peter Nanyonga',
  nextOfKinRelationship: 'Spouse',
  nextOfKinPhone: '+256 701 556 024',
  nextOfKinAddress: 'Kampala, Uganda',
  role: 'member',
}

export const initialTransactions: Transaction[] = [
  { id: '1', type: 'deposit', description: 'Monthly savings contribution', date: '2024-11-18', amount: 250000, reference: 'SAV-8042-1193' },
  { id: '2', type: 'loan_repayment', description: 'Business loan repayment', date: '2024-11-12', amount: -320000, reference: 'REP-8042-1038' },
  { id: '3', type: 'deposit', description: 'Monthly savings contribution', date: '2024-10-18', amount: 250000, reference: 'SAV-8042-1052' },
  { id: '4', type: 'loan_disbursement', description: 'Business growth loan', date: '2024-10-04', amount: 4200000, reference: 'LON-8042-0271' },
  { id: '5', type: 'deposit', description: 'Additional savings', date: '2024-09-20', amount: 150000, reference: 'SAV-8042-0986' },
]

export const savingsTrend = [
  { month: 'Jan', savings: 420000, repayments: 280000 },
  { month: 'Feb', savings: 460000, repayments: 300000 },
  { month: 'Mar', savings: 390000, repayments: 315000 },
  { month: 'Apr', savings: 530000, repayments: 310000 },
  { month: 'May', savings: 480000, repayments: 340000 },
  { month: 'Jun', savings: 600000, repayments: 320000 },
  { month: 'Jul', savings: 550000, repayments: 350000 },
  { month: 'Aug', savings: 710000, repayments: 330000 },
  { month: 'Sep', savings: 660000, repayments: 340000 },
  { month: 'Oct', savings: 790000, repayments: 320000 },
  { month: 'Nov', savings: 820000, repayments: 320000 },
  { month: 'Dec', savings: 860000, repayments: 0 },
]

export const initialMembers: MemberRow[] = [
  { id: 'm1', fullName: 'Amara Nanyonga', membershipNumber: 'EV-2024-00842', email: 'amara.nanyonga@email.com', phone: '+256 772 840 192', status: 'Active', joinedAt: '2022-08-16', savings: 8750000 },
  { id: 'm2', fullName: 'David Okello', membershipNumber: 'EV-2024-00841', email: 'david.okello@email.com', phone: '+256 701 339 521', status: 'Active', joinedAt: '2022-08-14', savings: 6420000 },
  { id: 'm3', fullName: 'Grace Atim', membershipNumber: 'EV-2024-00840', email: 'grace.atim@email.com', phone: '+256 782 414 808', status: 'Pending', joinedAt: '2024-11-21', savings: 450000 },
  { id: 'm4', fullName: 'Brian Ssemanda', membershipNumber: 'EV-2024-00839', email: 'brian.ssemanda@email.com', phone: '+256 754 908 201', status: 'Active', joinedAt: '2022-07-29', savings: 11250000 },
  { id: 'm5', fullName: 'Sarah Namusoke', membershipNumber: 'EV-2024-00838', email: 'sarah.namusoke@email.com', phone: '+256 706 233 417', status: 'Suspended', joinedAt: '2021-11-05', savings: 3100000 },
]

export const currency = new Intl.NumberFormat('en-UG', {
  style: 'currency',
  currency: 'UGX',
  maximumFractionDigits: 0,
})

export function titleCase(value: string) {
  return value.replaceAll('_', ' ').replace(/\b\w/g, (letter) => letter.toUpperCase())
}
