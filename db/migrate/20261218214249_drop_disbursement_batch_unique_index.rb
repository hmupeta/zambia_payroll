class DropDisbursementBatchUniqueIndex < ActiveRecord::Migration[8.1]
  def change
    # Retry batches create additional rows for the same run + bank, so the
    # original batch and its retries need to coexist.
    remove_index :disbursement_batches, name: "idx_batches_run_bank", if_exists: true
  end
end
