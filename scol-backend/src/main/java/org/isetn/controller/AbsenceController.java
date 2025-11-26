package org.isetn.controller;

import org.isetn.entities.Absence;
import org.isetn.entities.Etudiant;
import org.isetn.repository.AbsenceRepository;
import org.isetn.repository.EtudiantRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@RestController
@CrossOrigin(origins = "*")
@RequestMapping("/api")
public class AbsenceController {

    @Autowired
    private AbsenceRepository absenceRepository;

    @Autowired
    private EtudiantRepository etudiantRepository;

    // Get all absences
    @GetMapping("/absences")
    public List<Absence> getAllAbsences() {
        return absenceRepository.findAll();
    }

    // Get absences by student ID
    @GetMapping("/absences/etudiant/{nce}")
    public ResponseEntity<?> getAbsencesByEtudiant(@PathVariable Long nce) {
        Etudiant etudiant = etudiantRepository.findById(nce).orElse(null);
        if (etudiant == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body("Student not found");
        }
        List<Absence> absences = absenceRepository.findByEtudiant(etudiant);
        return ResponseEntity.ok(absences);
    }

    // Get absence statistics (total hours by subject)
    @GetMapping("/absences/statistics/{nce}")
    public ResponseEntity<?> getAbsenceStatistics(@PathVariable Long nce) {
        Etudiant etudiant = etudiantRepository.findById(nce).orElse(null);
        if (etudiant == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body("Student not found");
        }

        List<Object[]> stats = absenceRepository.getTotalAbsencesByMatiere(etudiant);
        
        // Convert to a more readable format
        Map<String, Object> result = new HashMap<>();
        result.put("etudiant", etudiant);
        result.put("statistics", stats);
        
        return ResponseEntity.ok(result);
    }

    // Get total absences by class and subject
    @GetMapping("/absences/classe/{classeId}/matiere/{matiereId}")
    public ResponseEntity<?> getAbsenceTotalsByClasseAndMatiere(
            @PathVariable Long classeId,
            @PathVariable Long matiereId) {
        List<Object[]> stats = absenceRepository
                .getAbsenceTotalsByClasseAndMatiere(classeId, matiereId);

        return ResponseEntity.ok(
                stats.stream().map(row -> {
                    Map<String, Object> item = new HashMap<>();
                    item.put("nce", row[0]);
                    item.put("nom", row[1]);
                    item.put("prenom", row[2]);
                    item.put("totalHours", row[3]);
                    return item;
                }).collect(Collectors.toList())
        );
    }

    // Create new absence
    @PostMapping("/absences")
    public ResponseEntity<?> createAbsence(@RequestBody Absence absence) {
        try {
            Absence savedAbsence = absenceRepository.save(absence);
            return ResponseEntity.ok(savedAbsence);
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body("Failed to create absence: " + e.getMessage());
        }
    }

    // Update absence
    @PutMapping("/absences/{id}")
    public ResponseEntity<?> updateAbsence(@PathVariable Long id, @RequestBody Absence absence) {
        if (!absenceRepository.existsById(id)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body("Absence not found");
        }
        
        absence.setId(id);
        Absence updatedAbsence = absenceRepository.save(absence);
        return ResponseEntity.ok(updatedAbsence);
    }

    // Delete absence
    @DeleteMapping("/absences/{id}")
    public ResponseEntity<?> deleteAbsence(@PathVariable Long id) {
        if (!absenceRepository.existsById(id)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body("Absence not found");
        }
        
        absenceRepository.deleteById(id);
        return ResponseEntity.ok("Absence deleted successfully");
    }
}