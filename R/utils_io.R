#' Safely Save RDS File with Lock
#'
#' Saves an R object to an `.rds` file using a simple file-based lock to prevent 
#' concurrent writes. If the file is locked by another process, it retries until 
#' success or `max_attempts` is reached.
#'
#' @param object The R object to save.
#' @param path The file path to save the object to (should end in `.rds`).
#' @param wait Total wait time in seconds before giving up (default is 5).
#' @param max_attempts Number of retry attempts (default is 10).
#'
#' @return Invisibly returns TRUE on success.
#' @keywords internal
#'
.safe_save_rds <- function(object, path, wait = 5, max_attempts = 10) {
  lockfile <- paste0(path, ".lock")
  attempts <- 0

  repeat {
    if (!file.exists(lockfile)) {
      # Create lock
      file.create(lockfile)

      # Double-check in case of race
      if (file.exists(lockfile)) {
        on.exit(unlink(lockfile), add = TRUE)
        saveRDS(object, path)
        return(invisible(TRUE))
      }
    }

    # If locked, wait and retry
    attempts <- attempts + 1
    if (attempts >= max_attempts) {
      stop("Could not acquire lock on file after multiple attempts.")
    }
    Sys.sleep(wait / max_attempts)
  }
}

#' Safely Read RDS File with Lock Awareness
#'
#' Reads an `.rds` file safely by checking if a `.lock` file exists, indicating 
#' that another process may be writing. Retries until the lock disappears or 
#' `max_attempts` is exceeded.
#'
#' @param path The path to the `.rds` file.
#' @param wait Total wait time in seconds before giving up (default is 5).
#' @param max_attempts Number of retry attempts (default is 10).
#'
#' @return The deserialized R object.
#' @keywords internal
#'
.safe_read_rds <- function(path, wait = 5, max_attempts = 10) {
  lockfile <- paste0(path, ".lock")
  attempts <- 0

  repeat {
    if (!file.exists(lockfile)) {
      # No one is writing; safe to read
      return(readRDS(path))
    }

    # Wait and retry
    attempts <- attempts + 1
    if (attempts >= max_attempts) {
      stop("File is locked for too long; cannot read.")
    }
    Sys.sleep(wait / max_attempts)
  }
}

#' Save an `agentr` object to a file
#'
#' Saves an [`AgentCore`], [`CognitiveState`], [`AffectiveState`], or
#' [`Scaffolder`] object to a specified `.rds` file. `AgentSpec`,
#' `SubsystemSpec`, `MemorySpec`, `DesignReviewSpec`, `AgentScaffoldState`,
#' and `IntelligentAgent` are also supported.
#'
#' @param agent An object created by `agentr`.
#' @param file_path File path where the object should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' core <- AgentCore$new(name = "Reviewer")
#' path <- tempfile(fileext = ".rds")
#' save_agent(core, path)
#' file.exists(path)
#' @export
save_agent <- function(agent, file_path) {
  valid_classes <- c(
    "AgentCore",
    "CognitiveState",
    "AffectiveState",
    "Scaffolder",
    "AgentSpec",
    "SubsystemSpec",
    "MemorySpec",
    "KnowledgeSpec",
    "KnowledgeProposal",
    "KnowledgeProposalState",
    "MemoryProposal",
    "MemoryProposalState",
    "DesignReviewSpec",
    "AgentScaffoldState",
    "IntelligentAgent"
  )
  if (!any(vapply(valid_classes, function(class_name) inherits(agent, class_name), logical(1)))) {
    stop("Object is not a supported `agentr` core object.", call. = FALSE)
  }
  .safe_save_rds(agent, file_path)
  invisible(TRUE)
}

#' Save an `AgentSpec` to a file
#'
#' Saves an [`AgentSpec`] object to a specified `.rds` file.
#'
#' @param spec An [`AgentSpec`] object.
#' @param file_path File path where the object should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' spec <- AgentSpec$new(task = "Audit", agent_name = "Reviewer")
#' path <- tempfile(fileext = ".rds")
#' save_agent_spec(spec, path)
#' file.exists(path)
#' @export
save_agent_spec <- function(spec, file_path) {
  if (!inherits(spec, "AgentSpec")) {
    stop("`spec` must be an `AgentSpec`.", call. = FALSE)
  }
  spec$validate()
  .safe_save_rds(spec, file_path)
  invisible(TRUE)
}

#' Load an `AgentSpec` from a file
#'
#' Loads a saved [`AgentSpec`] object from an `.rds` file.
#'
#' @param file_path File path from which to load the object.
#'
#' @return An [`AgentSpec`] object.
#' @examples
#' spec <- AgentSpec$new(task = "Audit", agent_name = "Reviewer")
#' path <- tempfile(fileext = ".rds")
#' save_agent_spec(spec, path)
#' restored <- load_agent_spec(path)
#' class(restored)
#' @export
load_agent_spec <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  spec <- .safe_read_rds(file_path)
  if (!inherits(spec, "AgentSpec")) {
    stop("Loaded object is not an `AgentSpec`.", call. = FALSE)
  }
  spec$validate()
  spec
}

#' Save a `SubsystemSpec` to a file
#'
#' Saves a [`SubsystemSpec`] object to a specified `.rds` file.
#'
#' @param spec A [`SubsystemSpec`] object.
#' @param file_path File path where the object should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' design <- SubsystemSpec$new(ae = AEConfig$new())
#' path <- tempfile(fileext = ".rds")
#' save_subsystem_spec(design, path)
#' file.exists(path)
#' @export
save_subsystem_spec <- function(spec, file_path) {
  if (!inherits(spec, "SubsystemSpec")) {
    stop("`spec` must be a `SubsystemSpec`.", call. = FALSE)
  }
  spec$validate()
  .safe_save_rds(spec, file_path)
  invisible(TRUE)
}

#' Load a `SubsystemSpec` from a file
#'
#' Loads a saved [`SubsystemSpec`] object from an `.rds` file.
#'
#' @param file_path File path from which to load the object.
#'
#' @return A [`SubsystemSpec`] object.
#' @examples
#' design <- SubsystemSpec$new(ae = AEConfig$new())
#' path <- tempfile(fileext = ".rds")
#' save_subsystem_spec(design, path)
#' restored <- load_subsystem_spec(path)
#' class(restored)
#' @export
load_subsystem_spec <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  spec <- .safe_read_rds(file_path)
  if (!inherits(spec, "SubsystemSpec")) {
    stop("Loaded object is not a `SubsystemSpec`.", call. = FALSE)
  }
  spec$validate()
  spec
}

#' Save a `MemorySpec` to a file
#'
#' Saves a [`MemorySpec`] object to a specified `.rds`, `.json`, or `.yaml`
#' file.
#'
#' @param spec A [`MemorySpec`] object.
#' @param file_path File path where the object should be saved.
#' @param format File format, either `rds`, `json`, or `yaml`.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' field <- memory_field("draft", "Current draft", "context", persistence = "session")
#' memory <- MemorySpec$new(fields = list(field))
#' path <- tempfile(fileext = ".rds")
#' save_memory_spec(memory, path)
#' file.exists(path)
#' @export
save_memory_spec <- function(spec, file_path, format = c("rds", "json", "yaml")) {
  if (!inherits(spec, "MemorySpec")) {
    stop("`spec` must be a `MemorySpec`.", call. = FALSE)
  }
  spec$validate()
  format <- .spec_file_format(file_path, format)
  spec_list <- spec$to_list()
  if (identical(format, "json")) {
    .safe_save_json(.preserve_spec_arrays(spec_list), file_path)
  } else if (identical(format, "yaml")) {
    .safe_save_yaml(spec_list, file_path)
  } else {
    .safe_save_rds(spec, file_path)
  }
  invisible(TRUE)
}

#' Save a `MemorySpec` as JSON
#'
#' @param spec A [`MemorySpec`] object.
#' @param file_path File path where the JSON should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' field <- memory_field("draft", "Current draft", "context", persistence = "session")
#' memory <- MemorySpec$new(fields = list(field))
#' path <- tempfile(fileext = ".json")
#' save_memory_spec_json(memory, path)
#' file.exists(path)
#' @export
save_memory_spec_json <- function(spec, file_path) {
  save_memory_spec(spec, file_path, format = "json")
}

#' Save a `MemorySpec` as YAML
#'
#' @param spec A [`MemorySpec`] object.
#' @param file_path File path where the YAML should be saved.
#'
#' @return Invisibly returns `TRUE`.
#' @examples
#' field <- memory_field("draft", "Current draft", "context", persistence = "session")
#' memory <- MemorySpec$new(fields = list(field))
#' path <- tempfile(fileext = ".yaml")
#' save_memory_spec_yaml(memory, path)
#' file.exists(path)
#' @export
save_memory_spec_yaml <- function(spec, file_path) {
  save_memory_spec(spec, file_path, format = "yaml")
}

#' Load a `MemorySpec` from a file
#'
#' Loads a saved [`MemorySpec`] object from an `.rds`, `.json`, or `.yaml`
#' file.
#'
#' @param file_path File path from which to load the object.
#' @param format File format, either `rds`, `json`, or `yaml`.
#'
#' @return A [`MemorySpec`] object.
#' @examples
#' field <- memory_field("draft", "Current draft", "context", persistence = "session")
#' memory <- MemorySpec$new(fields = list(field))
#' path <- tempfile(fileext = ".rds")
#' save_memory_spec(memory, path)
#' restored <- load_memory_spec(path)
#' class(restored)
#' @export
load_memory_spec <- function(file_path, format = c("rds", "json", "yaml")) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  format <- .spec_file_format(file_path, format)
  if (identical(format, "json")) {
    return(load_memory_spec_json(file_path))
  }
  if (identical(format, "yaml")) {
    return(load_memory_spec_yaml(file_path))
  }
  spec <- .safe_read_rds(file_path)
  if (!inherits(spec, "MemorySpec")) {
    stop("Loaded object is not a `MemorySpec`.", call. = FALSE)
  }
  spec$validate()
  spec
}

#' Load a `MemorySpec` from JSON
#'
#' @param file_path File path from which to load the JSON.
#'
#' @return A [`MemorySpec`] object.
#' @examples
#' field <- memory_field("draft", "Current draft", "context", persistence = "session")
#' memory <- MemorySpec$new(fields = list(field))
#' path <- tempfile(fileext = ".json")
#' save_memory_spec_json(memory, path)
#' restored <- load_memory_spec_json(path)
#' class(restored)
#' @export
load_memory_spec_json <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  .memory_spec_from_list(load_json_file(file_path, simplifyVector = FALSE))
}

#' Load a `MemorySpec` from YAML
#'
#' @param file_path File path from which to load the YAML.
#'
#' @return A [`MemorySpec`] object.
#' @examples
#' field <- memory_field("draft", "Current draft", "context", persistence = "session")
#' memory <- MemorySpec$new(fields = list(field))
#' path <- tempfile(fileext = ".yaml")
#' save_memory_spec_yaml(memory, path)
#' restored <- load_memory_spec_yaml(path)
#' class(restored)
#' @export
load_memory_spec_yaml <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  .memory_spec_from_list(load_yaml_file(file_path))
}

#' Load an `agentr` object from a file
#'
#' Loads an `agentr` core object from a saved `.rds` file.
#'
#' @param file_path File path from which to load the object.
#'
#' @return An object created by `agentr`.
#' @examples
#' core <- AgentCore$new(name = "Reviewer")
#' path <- tempfile(fileext = ".rds")
#' save_agent(core, path)
#' restored <- load_agent(path)
#' class(restored)
#' @export
load_agent <- function(file_path) {
  if (!file.exists(file_path)) {
    stop("File does not exist: ", file_path, call. = FALSE)
  }
  agent <- .safe_read_rds(file_path)
  valid_classes <- c(
    "AgentCore",
    "CognitiveState",
    "AffectiveState",
    "Scaffolder",
    "AgentSpec",
    "SubsystemSpec",
    "MemorySpec",
    "KnowledgeSpec",
    "KnowledgeProposal",
    "KnowledgeProposalState",
    "MemoryProposal",
    "MemoryProposalState",
    "DesignReviewSpec",
    "AgentScaffoldState",
    "IntelligentAgent"
  )
  if (!any(vapply(valid_classes, function(class_name) inherits(agent, class_name), logical(1)))) {
    stop("Loaded object is not a supported `agentr` core object.", call. = FALSE)
  }
  agent
}

#' Backup an `agentr` object with a timestamped filename
#'
#' Saves a timestamped backup of an `agentr` core object to a specified
#' directory.
#'
#' @param agent An object created by `agentr`.
#' @param dir Backup directory. Must be supplied explicitly.
#'
#' @return Invisibly returns the backup file path.
#' @examples
#' path <- backup_agent(AgentCore$new(), tempfile())
#' file.exists(path)
#' @export
backup_agent <- function(agent, dir) {
  if (missing(dir) || !nzchar(dir)) {
    stop("`dir` must be supplied explicitly.", call. = FALSE)
  }
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE)
  timestamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
  object_name <- if (!is.null(agent$name)) agent$name else class(agent)[1]
  file_path <- file.path(dir, paste0(object_name, "_", timestamp, ".rds"))
  .safe_save_rds(agent, file_path)
  invisible(file_path)
}
