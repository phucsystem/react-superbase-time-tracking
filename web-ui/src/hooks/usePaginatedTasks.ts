import { useState, useEffect } from 'react'
import { Task } from '../types'
import { supabase } from '../utils/supabase'
import { useAuth } from './useAuth'

interface PaginatedTasksResponse {
  tasks: (Task & {
    total_time?: number;
    vendor_name?: string;
    project_name?: string
  })[]
  totalCount: number
  totalPages: number
  loading: boolean
  error: string | null
}

export const usePaginatedTasks = (currentPage: number, itemsPerPage: number = 15) => {
  const [data, setData] = useState<PaginatedTasksResponse>({
    tasks: [],
    totalCount: 0,
    totalPages: 0,
    loading: true,
    error: null
  })

  const { user } = useAuth()
  const [vendorFilter, setVendorFilter] = useState<{
    vendorId?: string
    vendorName?: string
  }>({})

  useEffect(() => {
    fetchPaginatedTasks(currentPage, itemsPerPage)
  }, [currentPage, user])

  const fetchPaginatedTasks = async (page: number, limit: number) => {
    setData(prev => ({ ...prev, loading: true, error: null }))

    try {
      let vendorId: string | undefined = undefined
      let fetchedVendorName: string | null = null

      if (user?.user_metadata?.role === 'vendor') {
        const { data: vendorData, error: vendorError } = await supabase
          .from('vendors')
          .select('id, email, name')
          .eq('email', user.email)
          .single()

        if (vendorError) throw vendorError
        vendorId = vendorData?.id
        fetchedVendorName = vendorData?.name || null
      }

      setVendorFilter({ vendorId, vendorName: fetchedVendorName })

      // Get total count first
      let countQuery = supabase
        .from('tasks')
        .select('id', { count: 'exact', head: true })

      if (vendorId) {
        countQuery = countQuery.eq('vendor_id', vendorId)
      }

      const { count: totalCount, error: countError } = await countQuery
      if (countError) throw countError

      // Fetch paginated data
      const from = (page - 1) * limit
      const to = from + limit - 1

      let dataQuery = supabase
        .from('tasks')
        .select(`
          *,
          vendors(name),
          projects(name),
          time_entries(task_id, duration)
        `)
        .range(from, to)
        .order('created_at', { ascending: false })

      if (vendorId) {
        dataQuery = dataQuery.eq('vendor_id', vendorId)
      }

      const { data: tasksData, error: dataError } = await dataQuery

      if (dataError) throw dataError

      // Process data with time aggregation
      const tasksWithTotals = (tasksData || []).map((task: any) => {
        const totalTime = (task.time_entries || [])
          .reduce((sum: number, entry: any) => sum + (entry.duration || 0), 0)

        return {
          ...task,
          vendor_name: task.vendors?.name,
          project_name: task.projects?.name,
          total_time: totalTime
        }
      })

      setData({
        tasks: tasksWithTotals,
        totalCount: totalCount || 0,
        totalPages: Math.ceil((totalCount || 0) / limit),
        loading: false,
        error: null
      })
    } catch (error) {
      console.error('Error fetching paginated tasks:', error)
      setData(prev => ({
        ...prev,
        loading: false,
        error: error instanceof Error ? error.message : 'Failed to fetch tasks'
      }))
    }
  }

  return {
    ...data,
    vendorFilter,
    refetch: () => fetchPaginatedTasks(currentPage, itemsPerPage)
  }
}