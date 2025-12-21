import { Pagination as MuiPagination } from '@mui/material'
import { createTheme, ThemeProvider } from '@mui/material/styles'

interface PaginationComponentProps {
  currentPage: number
  totalPages: number
  totalCount: number
  itemsPerPage: number
  onPageChange: (page: number) => void
  loading?: boolean
}

// Custom theme to match Tailwind design
const paginationTheme = createTheme({
  palette: {
    primary: {
      main: '#2563eb' // blue-600
    }
  },
  components: {
    MuiPagination: {
      styleOverrides: {
        root: {
          display: 'flex',
          justifyContent: 'center',
          padding: '1rem 0'
        },
        ul: {
          '& .MuiPaginationItem-root': {
            color: '#4b5563', // gray-600
            fontSize: '0.875rem', // text-sm
            fontWeight: '500',
            '&:hover': {
              backgroundColor: '#f3f4f6' // gray-100
            }
          },
          '& .MuiPaginationItem-page.Mui-selected': {
            backgroundColor: '#2563eb', // blue-600
            color: 'white',
            '&:hover': {
              backgroundColor: '#1d4ed8' // blue-700
            }
          }
        }
      }
    }
  }
})

const PaginationComponent = ({
  currentPage,
  totalPages,
  totalCount,
  itemsPerPage,
  onPageChange,
  loading = false
}: PaginationComponentProps) => {
  if (totalPages <= 1) return null

  // Handle edge case when there are no items
  if (totalCount === 0) {
    return (
      <ThemeProvider theme={paginationTheme}>
        <div className="flex flex-col items-center space-y-2">
          <div className="text-sm text-gray-600">
            Showing 0 of 0 tasks
          </div>
          <MuiPagination
            count={totalPages}
            page={currentPage}
            onChange={(_, value) => onPageChange(value)}
            disabled={loading}
            color="primary"
            showFirstButton
            showLastButton
            size="medium"
          />
        </div>
      </ThemeProvider>
    )
  }

  const startItem = (currentPage - 1) * itemsPerPage + 1
  const endItem = Math.min(currentPage * itemsPerPage, totalCount)

  return (
    <ThemeProvider theme={paginationTheme}>
      <div className="flex flex-col items-center space-y-2">
        <MuiPagination
          count={totalPages}
          page={currentPage}
          onChange={(_, value) => onPageChange(value)}
          disabled={loading}
          color="primary"
          showFirstButton
          showLastButton
          size="medium"
        />
      </div>
    </ThemeProvider>
  )
}

export default PaginationComponent