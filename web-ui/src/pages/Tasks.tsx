import { useState } from 'react'
import { Plus } from 'lucide-react'
import { Task } from '../types'
import TaskForm from '../components/TaskForm'
import TaskList from '../components/TaskList'
import PaginationComponent from '../components/PaginationComponent'
import { usePaginatedTasks } from '../hooks/usePaginatedTasks'

const ITEMS_PER_PAGE = 15

const Tasks = () => {
  const [showForm, setShowForm] = useState(false)
  const [editingTask, setEditingTask] = useState<Task | null>(null)
  const [currentPage, setCurrentPage] = useState(1)

  const {
    tasks,
    totalCount,
    totalPages,
    loading,
    error,
    vendorFilter,
    refetch
  } = usePaginatedTasks(currentPage, ITEMS_PER_PAGE)

  const handleAddTask = () => {
    setEditingTask(null)
    setShowForm(true)
  }

  const handleEditTask = (task: Task) => {
    setEditingTask(task)
    setShowForm(true)
  }

  const handleTaskSaved = () => {
    setShowForm(false)
    setEditingTask(null)
    setCurrentPage(1) // Reset to first page after save
    refetch()
  }

  const handleDeleteTask = async (taskId: string) => {
    try {
      const { supabase } = await import('../utils/supabase')
      const { error } = await supabase
        .from('tasks')
        .delete()
        .eq('id', taskId)

      if (error) throw error

      // Adjust current page if deleting last item on page
      const currentPageItems = tasks.length
      const isFirstPage = currentPage === 1
      const isLastPage = currentPage === totalPages

      if (currentPageItems === 1 && !isFirstPage) {
        setCurrentPage(currentPage - 1)
      } else {
        refetch()
      }
    } catch (error) {
      console.error('Error deleting task:', error)
    }
  }

  const handlePageChange = (page: number) => {
    setCurrentPage(page)
  }

  if (loading && tasks.length === 0) {
    return <div className="flex justify-center py-8">Loading...</div>
  }

  if (error) {
    return (
      <div className="flex justify-center py-8 text-red-600">
        Error: {error}
      </div>
    )
  }

  return (
    <div className="max-w-6xl mx-auto">
      <div className="flex justify-between items-center mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">
            Tasks {vendorFilter.vendorName && `- ${vendorFilter.vendorName}`}
          </h1>
          <p className="text-sm text-gray-600 mt-1">
            Total: {totalCount} task{totalCount !== 1 ? 's' : ''}
          </p>
        </div>
        <button
          onClick={handleAddTask}
          className="bg-blue-600 text-white px-4 py-2 rounded-lg hover:bg-blue-700 flex items-center space-x-2"
        >
          <Plus className="h-4 w-4" />
          <span>Add Task</span>
        </button>
      </div>

      {showForm && (
        <TaskForm
          task={editingTask}
          onSave={handleTaskSaved}
          onCancel={() => setShowForm(false)}
        />
      )}

      <TaskList
        tasks={tasks}
        onEdit={handleEditTask}
        onDelete={handleDeleteTask}
        loading={loading && currentPage !== 1}
      />

      <PaginationComponent
        currentPage={currentPage}
        totalPages={totalPages}
        totalCount={totalCount}
        itemsPerPage={ITEMS_PER_PAGE}
        onPageChange={handlePageChange}
        loading={loading}
      />
    </div>
  )
}

export default Tasks