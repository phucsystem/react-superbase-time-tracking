import { useState, useEffect } from 'react'
import { TimeEntry } from '../types'
import { supabase } from '../utils/supabase'
import { useAuth } from './useAuth'

interface PaginatedRecentEntriesResponse {
  entries: TimeEntry[]
  totalCount: number
  totalPages: number
  loading: boolean
  error: string | null
}

export const usePaginatedRecentEntries = (currentPage: number, itemsPerPage: number = 10) => {
  const [data, setData] = useState<PaginatedRecentEntriesResponse>({
    entries: [],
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
    fetchPaginatedEntries(currentPage, itemsPerPage)
  }, [currentPage, user])

  const fetchPaginatedEntries = async (page: number, limit: number) => {
    setData(prev => ({ ...prev, loading: true, error: null }))

    try {
      let vendorId: string | undefined = undefined
      let fetchedVendorName: string | null = null

      // Apply vendor filter for vendor role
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
        .from('time_entries')
        .select('id', { count: 'exact', head: true })

      // Apply vendor filter to count query if needed
      if (vendorId) {
        countQuery = countQuery.eq('vendor_id', vendorId)
      }

      const { count: totalCount, error: countError } = await countQuery
      if (countError) throw countError

      // Fetch paginated data with relations
      const from = (page - 1) * limit
      const to = from + limit - 1

      let dataQuery = supabase
        .from('time_entries')
        .select(`
          *,
          tasks (
            title,
            project,
            project_id,
            projects (
              name
            )
          ),
          vendors (name)
        `)
        .range(from, to)
        .order('created_at', { ascending: false })

      // Apply vendor filter to data query if needed
      if (vendorId) {
        dataQuery = dataQuery.eq('vendor_id', vendorId)
      }

      const { data: entriesData, error: dataError } = await dataQuery

      if (dataError) throw dataError

      setData({
        entries: entriesData || [],
        totalCount: totalCount || 0,
        totalPages: Math.ceil((totalCount || 0) / limit),
        loading: false,
        error: null
      })
    } catch (error) {
      console.error('Error fetching paginated recent entries:', error)
      setData(prev => ({
        ...prev,
        loading: false,
        error: error instanceof Error ? error.message : 'Failed to fetch recent entries'
      }))
    }
  }

  return {
    ...data,
    vendorFilter,
    refetch: () => fetchPaginatedEntries(currentPage, itemsPerPage)
  }
}