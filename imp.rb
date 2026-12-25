class Imp < Formula
  desc "Integrative Modeling Platform"
  homepage "https://integrativemodeling.org/"
  url "https://integrativemodeling.org/2.26.0/download/imp-2.26.0.tar.gz"
  sha256 "ceb55af471dcf2cac348dc49c4d5c422f01ab7048ff5f0011932a6936623d1e2"
  license all_of: ["LGPL-2.1-only", "GPL-3.0-only"]
  revision 1

  bottle do
    root_url "https://salilab.org/homebrew/bottles"
    sha256 arm64_tahoe:       "b9dfc1caadc3249f467dc03cc85ef613692b789f7bd39c54ae86dd335d146902"
    sha256 arm64_sequoia:     "e64f1c4939c60a866ca884bc219ffa055a8a369ac902c08d662aa29fa63759b5"
    sha256 arm64_golden_gate: "e347d600f134d8d9da31807878b3b7354e34ebce19c0b3d759bda1f22da1cc44"
  end

  depends_on "cereal" => :build
  depends_on "cmake" => :build
  depends_on "pkg-config" => :build
  depends_on "swig" => :build

  depends_on "abseil"
  depends_on "boost"
  depends_on "cgal"
  depends_on "eigen"
  depends_on "fftw"
  depends_on "gmp"
  depends_on "gsl"
  depends_on "hdf5"
  depends_on "jpeg-turbo"
  depends_on "libtiff"
  depends_on "mpfr"
  depends_on "open-mpi"
  depends_on "protobuf"
  depends_on "python@3.15"
  depends_on "salilab/salilab/ihm"
  depends_on "salilab/salilab/rmf"

  # We need C++17 support for protobuf
  fails_with gcc: "5"

  def install
    pybin = formula_opt_bin("python@3.15")/"python3.15"
    pyver = Language::Python.major_minor_version pybin
    args = std_cmake_args
    args << "-DCMAKE_CXX_FLAGS='-std=c++17'"
    args << "-DIMP_DISABLED_MODULES=scratch"
    args << "-DIMP_USE_SYSTEM_RMF=on"
    args << "-DIMP_USE_SYSTEM_IHM=on"
    args << ".."
    args << "-DCMAKE_INSTALL_PYTHONDIR=#{lib}/python#{pyver}/site-packages"
    # Otherwise linkage of _IMP_em2d.so fails on arm64 because it can't find
    # @rpath/libgcc_s.1.1.dylib
    gcclib = Formula["gcc"].lib/"gcc/current"
    args << "-DCMAKE_MODULE_LINKER_FLAGS=-L#{gcclib}"
    # Don't install in lib64 on Linux systems
    args << "-DCMAKE_INSTALL_LIBDIR=#{lib}"
    # Don't link against gperftools, even if they were found, since then the
    # bottle won't work on systems without gperftools installed
    args << "-DGPerfTools_found=0"
    # Don't link against log4cxx, even if available, since then the
    # bottle won't work on systems without log4cxx installed
    args << "-DLog4CXX_LIBRARY=Log4CXX_LIBRARY-NOTFOUND"
    args << "-DIMP_NO_LOG4CXX=1"
    # Help cmake to find CGAL
    ENV["CGAL_DIR"] = Formula["cgal"].lib/"cmake/CGAL"
    # Make sure we use Homebrew Python
    args << "-DPython3_EXECUTABLE:FILEPATH=#{pybin}"
    mkdir "build" do
      system "cmake", *args
      imppybins = []
      cd "bin" do
        imppybins = Dir.glob("*")
      end
      system "make"
      system "make", "install"
      cd bin do
        # Make sure binaries use Homebrew Python
        inreplace imppybins, /^#!.*python.*$/, "#!#{pybin}"
      end
      # Don't record the Homebrew compiler shim in the installed CMake config
      inreplace lib/"cmake/IMP/IMPConfig.cmake", Superenv.shims_path/ENV.cxx, ENV.cxx
    end
  end

  test do
    pythons = [formula_opt_bin("python@3.15")/"python3.15"]
    pythons.each do |python|
      system python, "-c", "import IMP; assert(IMP.__version__ == '#{version}')"
      system python, "-c", "import IMP.em2d; assert(IMP.em2d.__version__ == '#{version}')"
      system python, "-c", "import IMP.cgal; assert(IMP.cgal.__version__ == '#{version}')"
      system python, "-c", "import IMP.foxs; assert(IMP.foxs.__version__ == '#{version}')"
      system python, "-c", "import IMP.multifit; assert(IMP.multifit.__version__ == '#{version}')"
      system python, "-c", "import IMP.cnmultifit; assert(IMP.cnmultifit.__version__ == '#{version}')"
      system python, "-c", "import IMP.npctransport; assert(IMP.npctransport.__version__ == '#{version}')"
      system python, "-c", "import IMP.bayesianem; assert(IMP.bayesianem.__version__ == '#{version}')"
      system python, "-c", "import IMP.sampcon; assert(IMP.sampcon.__version__ == '#{version}')"
      system python, "-c", <<~PYTHON
        import IMP, RMF, os
        name = IMP.create_temporary_file_name('assignments', '.hdf5')
        root = RMF.HDF5.create_file(name)
        del root
        os.unlink(name)
      PYTHON
      system python, "-c", <<~PYTHON
        import IMP.rmf, RMF
        b = RMF.BufferHandle()
        r = RMF.create_rmf_buffer(b)
        m = IMP.Model()
        p = IMP.Particle(m)
        IMP.rmf.add_particle(r, p)
      PYTHON
      system python, "-c", "import IMP.mpi; assert(IMP.mpi.__version__ == '#{version}')"
    end
    system "#{bin}/multifit"
    system "#{bin}/foxs"
  end
end
