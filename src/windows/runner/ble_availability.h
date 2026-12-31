// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#pragma once

#include <exception>
#include <winerror.h>
#include <winrt/base.h>

template <typename CheckConnection, typename Scan>
bool CheckBleAvailability(CheckConnection check_connection, Scan scan) {
  std::exception_ptr lookup_timeout;
  try {
    if (check_connection()) return true;
  } catch (const winrt::hresult_error& error) {
    if (error.code() != HRESULT_FROM_WIN32(ERROR_TIMEOUT)) throw;
    lookup_timeout = std::current_exception();
  }

  if (scan()) return true;
  // No advertisement does not prove absence if Windows could not check for
  // a connection to a device that has stopped advertising.
  if (lookup_timeout) std::rethrow_exception(lookup_timeout);
  return false;
}
