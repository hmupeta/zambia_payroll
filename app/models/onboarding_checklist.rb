class OnboardingChecklist < ApplicationRecord
  STATUSES = %w[in_progress completed overdue].freeze

  belongs_to :employee
  has_many :onboarding_tasks, dependent: :destroy

  validates :employee_id, uniqueness: true
  validates :hire_date, presence: true
  validates :status, inclusion: { in: STATUSES }

  after_create :create_default_tasks

  DEFAULT_TASKS = [
    { category: "document",  title: "Collect NRC / passport copy",            assigned_to_role: "hr",              due_offset: 0  },
    { category: "document",  title: "Collect TPIN certificate",               assigned_to_role: "hr",              due_offset: 0  },
    { category: "document",  title: "Collect NAPSA registration form",        assigned_to_role: "hr",              due_offset: 0  },
    { category: "document",  title: "Collect NHIMA registration form",        assigned_to_role: "hr",              due_offset: 0  },
    { category: "document",  title: "Collect bank account details",           assigned_to_role: "hr",              due_offset: 0  },
    { category: "document",  title: "Sign employment contract",               assigned_to_role: "hr",              due_offset: 0  },
    { category: "statutory", title: "Register with NAPSA (employer portal)",  assigned_to_role: "payroll_manager", due_offset: 3  },
    { category: "statutory", title: "Register with NHIMA (employer portal)",  assigned_to_role: "payroll_manager", due_offset: 3  },
    { category: "statutory", title: "Link TPIN in ZRA PAYE portal",           assigned_to_role: "payroll_manager", due_offset: 3  },
    { category: "it",        title: "Provision email + system accounts",      assigned_to_role: "hr",              due_offset: 0  },
    { category: "team",      title: "Introduce to line manager & team",       assigned_to_role: "hr",              due_offset: 0  },
    { category: "training",  title: "Schedule induction / orientation",       assigned_to_role: "hr",              due_offset: 7  },
    { category: "training",  title: "Complete code of conduct & policy review", assigned_to_role: "hr",            due_offset: 14 }
  ].freeze

  def pending_count
    onboarding_tasks.where(completed_at: nil).count
  end

  def completed_count
    onboarding_tasks.where.not(completed_at: nil).count
  end

  def progress_percent
    total = onboarding_tasks.count
    return 100 if total.zero?
    ((completed_count.to_f / total) * 100).round
  end

  private

  def create_default_tasks
    DEFAULT_TASKS.each do |task|
      onboarding_tasks.create!(
        category:         task[:category],
        title:            task[:title],
        assigned_to_role: task[:assigned_to_role],
        due_date:         hire_date + task[:due_offset].days
      )
    end
  end
end
